import 'dart:convert';

/// The two synced entity types, named as on the wire.
enum SyncEntity {
  card(['name', 'barcode', 'barcodeFormat', 'color']),
  item(['name', 'completedAt']);

  const SyncEntity(this.fields);

  /// Every synced field; a creation sends all of them.
  final List<String> fields;

  static SyncEntity fromName(Object? name) => switch (name) {
    'card' => SyncEntity.card,
    'item' => SyncEntity.item,
    _ => throw const FormatException('Unknown entity type.'),
  };
}

/// Synced fields of one entity, keyed as on the wire, without its ID.
typedef EntityFields = Map<String, Object?>;

/// Reads a complete card or item from the server into its ID and fields.
/// Unknown fields are ignored.
(String, EntityFields) readEntity(SyncEntity entity, Object? json) {
  if (json is! Map<String, dynamic>) {
    throw const FormatException('Expected an entity object.');
  }
  final id = json['id'];
  if (id is! String) throw const FormatException('Missing entity ID.');
  final fields = <String, Object?>{};
  for (final field in entity.fields) {
    if (!json.containsKey(field)) {
      throw FormatException('Missing field $field.');
    }
    fields[field] = json[field];
  }
  if (!isValidFields(entity, fields)) {
    throw const FormatException('Invalid entity fields.');
  }
  return (id.toLowerCase(), fields);
}

/// Whether [fields] (some or all of the entity's) have the expected types.
bool isValidFields(SyncEntity entity, EntityFields fields) {
  for (final MapEntry(:key, :value) in fields.entries) {
    final valid = switch ((entity, key)) {
      (_, 'name') => value is String,
      (SyncEntity.card, 'barcode') => value is String,
      (SyncEntity.card, 'barcodeFormat') => value is String,
      (SyncEntity.card, 'color') => value is int,
      (SyncEntity.item, 'completedAt') => value == null || value is int,
      _ => false,
    };
    if (!valid) return false;
  }
  return true;
}

/// The answer to `GET /v1/state`.
class SyncSnapshot {
  final int revision;
  final Map<String, EntityFields> cards;
  final Map<String, EntityFields> items;

  const SyncSnapshot({
    required this.revision,
    required this.cards,
    required this.items,
  });

  Map<String, EntityFields> of(SyncEntity entity) =>
      entity == SyncEntity.card ? cards : items;

  factory SyncSnapshot.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Expected a snapshot object.');
    }
    return SyncSnapshot(
      revision: _readRevision(json['revision']),
      cards: _readCollection(SyncEntity.card, json['cards']),
      items: _readCollection(SyncEntity.item, json['items']),
    );
  }

  static Map<String, EntityFields> _readCollection(
    SyncEntity entity,
    Object? json,
  ) {
    if (json is! List) throw const FormatException('Expected a list.');
    return {
      for (final entry in json.map((e) => readEntity(entity, e)))
        entry.$1: entry.$2,
    };
  }
}

/// One entity's final state in a live revision.
class SyncChange {
  final SyncEntity entity;
  final String id;

  /// The complete entity, or `null` when it was deleted.
  final EntityFields? fields;

  const SyncChange({required this.entity, required this.id, this.fields});
}

/// A live `changed` event: everything one revision changed.
class SyncChangeEvent {
  final int revision;
  final List<SyncChange> changes;

  const SyncChangeEvent({required this.revision, required this.changes});

  factory SyncChangeEvent.fromJson(Object? json) {
    if (json is! Map<String, dynamic> || json['type'] != 'changed') {
      throw const FormatException('Expected a changed event.');
    }
    final changes = json['changes'];
    if (changes is! List) throw const FormatException('Expected changes.');
    return SyncChangeEvent(
      revision: _readRevision(json['revision']),
      changes: changes.map(_readChange).toList(),
    );
  }

  static SyncChange _readChange(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Expected a change.');
    }
    final entity = SyncEntity.fromName(json['entity']);
    switch (json['op']) {
      case 'upsert':
        final (id, fields) = readEntity(entity, json['data']);
        return SyncChange(entity: entity, id: id, fields: fields);
      case 'delete':
        final id = json['id'];
        if (id is! String) throw const FormatException('Missing ID.');
        return SyncChange(entity: entity, id: id.toLowerCase());
      default:
        throw const FormatException('Unknown change operation.');
    }
  }
}

int _readRevision(Object? value) {
  if (value is int && value >= 0) return value;
  throw const FormatException('Invalid revision.');
}

/// A refused edit and subsequent corrections to the same entry. The
/// last edit ID and installed household copy identify what was reviewed.
class RefusedChange {
  const RefusedChange({
    required this.entity,
    required this.id,
    required this.editId,
    required this.code,
    required this.fields,
    required this.household,
  });

  final SyncEntity entity;
  final String id;
  final String editId;
  final String? code;
  final EntityFields? fields;
  final EntityFields? household;

  static const householdDeleted = 'household_deleted';

  bool get isDeletion => fields == null;
  bool get canRetry =>
      household != null || (!isDeletion && code != householdDeleted);
  String? get name => (fields?['name'] ?? household?['name']) as String?;
}

/// A local change waiting for, or refused by, the server.
class QueuedEdit {
  final String editId;
  final SyncEntity entity;
  final String entityId;

  /// Fields to set, or `null` for a deletion.
  final EntityFields? fields;

  const QueuedEdit({
    required this.editId,
    required this.entity,
    required this.entityId,
    this.fields,
  });

  Map<String, Object?> toJson() => {
    'editId': editId,
    'entity': entity.name,
    'id': entityId,
    'op': fields == null ? 'delete' : 'set',
    if (fields != null) 'fields': fields,
  };
}

enum EditStatus { applied, ignored, rejected }

/// The server's outcome for one edit.
class EditResult {
  final String editId;
  final EditStatus status;
  final String? errorCode;

  const EditResult({
    required this.editId,
    required this.status,
    this.errorCode,
  });
}

/// The answer to `POST /v1/edits`.
class EditResults {
  final List<EditResult> results;
  final int revision;

  const EditResults({required this.results, required this.revision});

  factory EditResults.fromJson(Object? json) {
    if (json is! Map<String, dynamic> || json['results'] is! List) {
      throw const FormatException('Expected edit results.');
    }
    return EditResults(
      revision: _readRevision(json['revision']),
      results: (json['results'] as List).map(_readResult).toList(),
    );
  }

  static EditResult _readResult(Object? json) {
    if (json is! Map<String, dynamic> || json['editId'] is! String) {
      throw const FormatException('Expected an edit result.');
    }
    final status = switch (json['status']) {
      'applied' => EditStatus.applied,
      'ignored' => EditStatus.ignored,
      'rejected' => EditStatus.rejected,
      _ => throw const FormatException('Unknown edit status.'),
    };
    final error = json['error'];
    final code = error is Map<String, dynamic> ? error['code'] : null;
    return EditResult(
      editId: (json['editId'] as String).toLowerCase(),
      status: status,
      errorCode: code is String ? code : null,
    );
  }
}

/// Edits split into upload batches, in order.
typedef EditBatches =
    ({List<List<QueuedEdit>> batches, List<QueuedEdit> tooLarge});

/// Splits [edits] into `POST /v1/edits` bodies within the server's limits,
/// counting the UTF-8 bytes of the whole serialized body. An edit that is too
/// large even alone goes to `tooLarge` instead, since it can never be sent.
EditBatches batchEdits(
  List<QueuedEdit> edits, {
  required int maxEdits,
  required int maxBytes,
}) {
  // `{"edits":[` and `]}` around the comma-separated edits.
  const envelopeBytes = 12;
  final batches = <List<QueuedEdit>>[];
  final tooLarge = <QueuedEdit>[];
  var current = <QueuedEdit>[];
  var currentBytes = envelopeBytes;
  final entities = <(SyncEntity, String)>{};

  for (final edit in edits) {
    final bytes = utf8.encode(jsonEncode(edit.toJson())).length;
    if (envelopeBytes + bytes > maxBytes) {
      tooLarge.add(edit);
      continue;
    }
    final added = bytes + (current.isEmpty ? 0 : 1);
    // Wait for the first answer before sending a dependent edit. A
    // rejection must keep later corrections out of the automatic queue.
    final key = (edit.entity, edit.entityId);
    if (current.length == maxEdits ||
        currentBytes + added > maxBytes ||
        entities.contains(key)) {
      batches.add(current);
      current = [];
      currentBytes = envelopeBytes;
      entities.clear();
    }
    currentBytes += bytes + (current.isEmpty ? 0 : 1);
    entities.add(key);
    current.add(edit);
  }
  if (current.isNotEmpty) batches.add(current);
  return (batches: batches, tooLarge: tooLarge);
}
