import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/backup_data.model.dart';
import '../models/loyalty_card.model.dart';
import '../models/shopping_item.model.dart';
import 'barcode_format_codec.dart';
import 'first_sync.dart';
import 'sync_models.dart';

const _pending = 'pending';
const _acked = 'acked';
const _refused = 'refused';

typedef _Key = (SyncEntity, String);

/// Local sync bookkeeping, following the client consistency rules of the
/// contract (section 10).
///
/// Except for collections awaiting import review, synced tables equal the
/// installed server data (`sync_base`) with the local edits (`sync_edits`)
/// applied on top, in order. Every change to either side recomputes the
/// affected rows in the same transaction. Card usage counts and other local
/// columns are kept.
///
/// Edits are `pending` until the server answers, then `acked` until the
/// revision that contains them is installed, or `refused` when the server
/// rejected them. Refused edits stay visible but are no longer sent.
class SyncStore {
  final Database db;

  /// Incremented whenever a local change queues an edit.
  final queued = ValueNotifier(0);

  SyncStore(this.db);

  /// The installed revision, or `null` when no household data is installed
  /// and local changes are not queued.
  Future<int?> installedRevision([DatabaseExecutor? executor]) async {
    final rows = await (executor ?? db).query('sync_state');
    return rows.isEmpty ? null : rows.first['revision'] as int;
  }

  /// Imported collections stay local until the user completes reconciliation.
  Future<Set<SyncEntity>> pendingImports([DatabaseExecutor? executor]) async {
    final rows = await (executor ?? db).query('sync_import');
    return {for (final row in rows) SyncEntity.fromName(row['entity'])};
  }

  Future<Set<SyncEntity>> unsentCollections() async {
    if (await installedRevision() == null) return localCollectionsWithData();
    final rows = await db.query(
      'sync_edits',
      distinct: true,
      columns: ['entity'],
    );
    return {
      ...await pendingImports(),
      for (final row in rows) SyncEntity.fromName(row['entity']),
    };
  }

  /// Replace only included local collections. Never translate a restore
  /// into deletes or updates against the installed household.
  Future<void> restoreBackup(BackupData backup, {required bool linked}) {
    return db.transaction((txn) async {
      Future<void> replace(
        SyncEntity entity,
        Iterable<Map<String, Object?>> rows,
      ) async {
        final table = _tableOf(entity);
        await txn.delete(
          'sync_edits',
          where: 'entity = ?',
          whereArgs: [entity.name],
        );
        if (linked) {
          await txn.insert('sync_import', {
            'entity': entity.name,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
        await txn.delete(table);
        for (final row in rows) {
          await txn.insert(table, row);
        }
      }

      final cards = backup.loyaltyCards;
      final items = backup.shoppingItems;
      if (cards != null) {
        await replace(SyncEntity.card, cards.map((c) => c.toMap()));
      }
      if (items != null) {
        await replace(SyncEntity.item, items.map((i) => i.toMap()));
      }
    });
  }

  /// Queues a local change made in [txn], when sync is active. [before] and
  /// [after] are the synced fields, `null` when the entity does not exist.
  /// Only changed fields are sent; a creation sends them all.
  Future<void> queueChange(
    DatabaseExecutor txn,
    SyncEntity entity,
    String id,
    EntityFields? before,
    EntityFields? after,
  ) async {
    if (before == null && after == null) return;
    if (await installedRevision(txn) == null) return;
    if ((await pendingImports(txn)).contains(entity)) return;

    final EntityFields? fields;
    if (after == null) {
      fields = null;
    } else if (before == null) {
      fields = after;
    } else {
      fields = {
        for (final MapEntry(:key, :value) in after.entries)
          if (before[key] != value) key: value,
      };
      if (fields.isEmpty) return;
    }

    // Later changes to refused work stay with it.
    final refused = await txn.query(
      'sync_edits',
      columns: ['error_code'],
      where: 'entity = ? AND entity_id = ? AND status = ?',
      whereArgs: [entity.name, id.toLowerCase(), _refused],
      limit: 1,
    );
    await _insertEdit(
      txn,
      entity,
      id.toLowerCase(),
      fields,
      status: refused.isEmpty ? _pending : _refused,
      errorCode:
          refused.isEmpty ? null : refused.first['error_code'] as String?,
    );
    queued.value++;
  }

  /// Edits to upload, in order.
  Future<List<QueuedEdit>> pendingEdits() async {
    final rows = await db.query(
      'sync_edits',
      where: 'status = ?',
      whereArgs: [_pending],
      orderBy: 'seq',
    );
    return rows.map(_readEdit).toList();
  }

  Future<bool> hasOutstandingEdits() async =>
      (await db.query('sync_edits', columns: ['seq'], limit: 1)).isNotEmpty;

  /// Include the last installed household copy even when the local entry
  /// was deleted. Combine only the fields the user actually changed.
  Future<List<RefusedChange>> refusedWork() async {
    final rows = await db.rawQuery(
      'SELECT e.*, b.fields AS household FROM sync_edits e '
      'LEFT JOIN sync_base b ON e.entity = b.entity AND e.entity_id = b.id '
      'WHERE e.status = ? ORDER BY e.seq',
      [_refused],
    );
    final changes = <_Key, RefusedChange>{};
    for (final row in rows) {
      final edit = _readEdit(row);
      final key = (edit.entity, edit.entityId);
      final previous = changes[key];
      final raw = row['household'] as String?;
      changes[key] = RefusedChange(
        entity: edit.entity,
        id: edit.entityId,
        editId: edit.editId,
        code: previous?.code ?? row['error_code'] as String?,
        fields:
            edit.fields == null
                ? null
                : {...?previous?.fields, ...edit.fields!},
        household: raw == null ? null : jsonDecode(raw) as EntityFields,
      );
    }
    return changes.values.toList();
  }

  /// Refuses edits that cannot be sent, such as ones too large for any
  /// request, together with later edits of the same entities.
  Future<void> refuse(Iterable<String> editIds, String errorCode) {
    return db.transaction((txn) async {
      for (final editId in editIds) {
        await _refuseFrom(txn, editId, errorCode, const {});
      }
    });
  }

  /// Records the server's answer to an upload.
  Future<void> applyResults(EditResults response) {
    return db.transaction((txn) async {
      final installed = await installedRevision(txn);
      final answered = {for (final result in response.results) result.editId};
      final changed = <_Key>{};

      for (final result in response.results) {
        final rows = await txn.query(
          'sync_edits',
          where: 'edit_id = ? AND status != ?',
          whereArgs: [result.editId, _acked],
        );
        if (rows.isEmpty) continue;
        final row = rows.first;
        final key = (
          SyncEntity.fromName(row['entity']),
          row['entity_id'] as String,
        );

        switch (result.status) {
          case EditStatus.applied:
            if (installed != null && installed >= response.revision) {
              // The revision containing it is already installed.
              await txn.delete(
                'sync_edits',
                where: 'seq = ?',
                whereArgs: [row['seq']],
              );
              changed.add(key);
            } else {
              await txn.update(
                'sync_edits',
                {
                  'status': _acked,
                  'ack_revision': response.revision,
                  'error_code': null,
                },
                where: 'seq = ?',
                whereArgs: [row['seq']],
              );
            }
          case EditStatus.ignored:
            // The server deleted this entity: drop it and its local work.
            await txn.delete(
              'sync_edits',
              where: 'entity = ? AND entity_id = ?',
              whereArgs: [key.$1.name, key.$2],
            );
            await txn.delete(
              'sync_base',
              where: 'entity = ? AND id = ?',
              whereArgs: [key.$1.name, key.$2],
            );
            changed.add(key);
          case EditStatus.rejected:
            await _refuseFrom(
              txn,
              result.editId,
              result.errorCode ?? 'invalid_request',
              answered,
            );
        }
      }
      for (final key in changed) {
        await _recompute(txn, key);
      }
    });
  }

  /// Installs a full snapshot, even one older than the installed revision
  /// (the operator restored a backup), and reapplies local edits.
  Future<void> installSnapshot(SyncSnapshot snapshot) {
    return db.transaction((txn) => _install(txn, snapshot));
  }

  /// Collections with local data, to decide the first sync.
  Future<Set<SyncEntity>> localCollectionsWithData() async {
    return {
      for (final entity in SyncEntity.values)
        if ((await db.query(
          _tableOf(entity),
          columns: ['id'],
          limit: 1,
        )).isNotEmpty)
          entity,
    };
  }

  /// The synced fields of every local entry, by its local ID.
  Future<Map<String, EntityFields>> localEntities(SyncEntity entity) async {
    final rows = await db.query(_tableOf(entity));
    return {
      for (final row in rows) row['id'] as String: _fieldsOfRow(entity, row),
    };
  }

  /// Before the first snapshot, review both collections. Subsequent
  /// imports leave unrelated collections under normal sync.
  Future<FirstSyncLocal> reviewData() async {
    final scope =
        await installedRevision() == null
            ? SyncEntity.values
            : await pendingImports();
    return {for (final entity in scope) entity: await localEntities(entity)};
  }

  /// Completes the first sync after joining: applies a [FirstSyncPlan] per
  /// collection to the local data, queues its uploads and installs
  /// [snapshot], all in one transaction. Imported entries get fresh IDs
  /// that are saved before anything is sent, so an interrupted upload
  /// resumes with the same IDs. Local entries a plan neither keeps nor
  /// imports are removed. After a restore only imported collections are
  /// reconciled, leaving unrelated edits in the queue.
  Future<void> completeFirstSync(
    SyncSnapshot snapshot,
    Map<SyncEntity, FirstSyncPlan> plans, {
    required FirstSyncLocal expectedLocal,
  }) {
    return db.transaction((txn) async {
      final imports = await pendingImports(txn);
      final scope =
          await installedRevision(txn) == null ? SyncEntity.values : imports;
      if (!setEquals(scope.toSet(), expectedLocal.keys.toSet())) {
        throw const FirstSyncReviewChanged();
      }
      for (final entity in scope) {
        final expected = expectedLocal[entity]!;
        if ((expected.isNotEmpty || imports.contains(entity)) &&
            !plans.containsKey(entity)) {
          throw const FirstSyncReviewChanged();
        }
        final plan = plans[entity] ?? const FirstSyncPlan();
        final table = _tableOf(entity);
        // Rebuild in one transaction. Imported and household IDs can
        // overlap or even be swapped between two matching entries.
        final rows = await txn.query(table);
        if (rows.length != expected.length ||
            rows.any(
              (row) =>
                  !mapEquals(expected[row['id']], _fieldsOfRow(entity, row)),
            )) {
          throw const FirstSyncReviewChanged();
        }
        await txn.delete(table);
        final taken = <String>{};
        for (final row in rows) {
          final id = row['id'] as String;
          final target = plan.keep[id];
          if (target != null) {
            if (taken.add(target.toLowerCase())) {
              await txn.insert(table, {...row, 'id': target});
            }
          } else if (plan.import.contains(id)) {
            final freshId = const Uuid().v4();
            await txn.insert(table, {...row, 'id': freshId});
            await _insertEdit(
              txn,
              entity,
              freshId,
              plan.drafts[id] ?? _fieldsOfRow(entity, row),
              status: _pending,
            );
          }
        }

        for (final MapEntry(key: id, value: fields) in plan.edits.entries) {
          await _insertEdit(txn, entity, id, fields, status: _pending);
        }
      }
      await txn.delete('sync_import');
      await _install(txn, snapshot);
    });
  }

  Future<void> _install(Transaction txn, SyncSnapshot snapshot) async {
    final imports = await pendingImports(txn);
    final previous = await installedRevision(txn);
    await _keepRefusedCopies(
      txn,
      (key) => !snapshot.of(key.$1).containsKey(key.$2),
    );
    await txn.delete('sync_base');
    for (final entity in SyncEntity.values) {
      for (final MapEntry(key: id, value: fields)
          in snapshot.of(entity).entries) {
        await _writeBase(txn, (entity, id), fields);
      }
    }

    if (previous != null && snapshot.revision < previous) {
      // Acknowledged edits newer than the restored data were lost on the
      // server: send them again as new attempts.
      final lost = await txn.query(
        'sync_edits',
        columns: ['seq'],
        where: 'status = ? AND ack_revision > ?',
        whereArgs: [_acked, snapshot.revision],
      );
      for (final row in lost) {
        await txn.update(
          'sync_edits',
          {
            'status': _pending,
            'ack_revision': null,
            'edit_id': const Uuid().v4(),
          },
          where: 'seq = ?',
          whereArgs: [row['seq']],
        );
      }
    }

    await _setRevision(txn, snapshot.revision);
    await _retireAcked(txn, snapshot.revision);

    final keys = <_Key>{
      for (final entity in SyncEntity.values)
        for (final id in snapshot.of(entity).keys) (entity, id),
      ...await _editedKeys(txn),
    };
    for (final key in keys) {
      if (imports.contains(key.$1)) continue;
      await _recompute(txn, key);
    }
    // Anything else displayed is neither on the server nor local work.
    for (final entity in SyncEntity.values) {
      if (imports.contains(entity)) continue;
      final ids = {
        for (final key in keys)
          if (key.$1 == entity) key.$2,
      };
      final rows = await txn.query(_tableOf(entity), columns: ['id']);
      for (final row in rows) {
        final id = row['id'] as String;
        if (!ids.contains(id.toLowerCase())) {
          await txn.delete(_tableOf(entity), where: 'id = ?', whereArgs: [id]);
        }
      }
    }
  }

  /// Applies a live revision. Returns `false` when it cannot be applied
  /// because no data is installed or a revision was missed: fetch a fresh
  /// snapshot then. Revisions already installed are ignored.
  Future<bool> applyChangeEvent(SyncChangeEvent event) {
    return db.transaction((txn) async {
      final installed = await installedRevision(txn);
      if (installed == null) return false;
      if (event.revision <= installed) return true;
      if (event.revision != installed + 1) return false;

      final removed = {
        for (final change in event.changes)
          if (change.fields == null) (change.entity, change.id),
      };
      if (removed.isNotEmpty) await _keepRefusedCopies(txn, removed.contains);

      final keys = <_Key>{};
      for (final change in event.changes) {
        final key = (change.entity, change.id);
        keys.add(key);
        final fields = change.fields;
        if (fields == null) {
          await txn.delete(
            'sync_base',
            where: 'entity = ? AND id = ?',
            whereArgs: [key.$1.name, key.$2],
          );
        } else {
          await _writeBase(txn, key, fields);
        }
      }
      await _setRevision(txn, event.revision);
      keys.addAll(await _retireAcked(txn, event.revision));
      final imports = await pendingImports(txn);
      for (final key in keys) {
        if (imports.contains(key.$1)) continue;
        await _recompute(txn, key);
      }
      return true;
    });
  }

  /// Before a household deletion removes the base of a refused edit,
  /// preserve the complete local copy. The deleted ID cannot be reused.
  Future<void> _keepRefusedCopies(
    Transaction txn,
    bool Function(_Key) removed,
  ) async {
    final rows = await txn.rawQuery(
      'SELECT DISTINCT e.entity, e.entity_id FROM sync_edits e '
      'JOIN sync_base b ON e.entity = b.entity AND e.entity_id = b.id '
      'WHERE e.status = ?',
      [_refused],
    );
    for (final row in rows) {
      final key = (
        SyncEntity.fromName(row['entity']),
        row['entity_id'] as String,
      );
      if (!removed(key)) continue;
      final local = await _overlaid(txn, key);
      if (local == null) continue;
      await _deleteRefused(txn, key);
      await _insertEdit(
        txn,
        key.$1,
        key.$2,
        local,
        status: _refused,
        errorCode: RefusedChange.householdDeleted,
      );
    }
  }

  /// Recheck both versions inside the write transaction. An old dialog
  /// must never discard a newer correction or silently change its action.
  Future<bool> resolveRefused(RefusedChange change, {required bool retry}) {
    return db.transaction((txn) async {
      final key = (change.entity, change.id);
      final latest = await txn.query(
        'sync_edits',
        columns: ['edit_id'],
        where: 'entity = ? AND entity_id = ? AND status = ?',
        whereArgs: [key.$1.name, key.$2, _refused],
        orderBy: 'seq DESC',
        limit: 1,
      );
      if ((retry && !change.canRetry) ||
          latest.isEmpty ||
          latest.single['edit_id'] != change.editId ||
          !mapEquals(await _baseFields(txn, key), change.household)) {
        return false;
      }
      await _deleteRefused(txn, key);
      if (retry) {
        await _insertEdit(txn, key.$1, key.$2, change.fields, status: _pending);
      }
      await _recompute(txn, key);
      return true;
    });
  }

  /// Forgets all sync bookkeeping, keeping the displayed data. Used when
  /// the device leaves the household.
  Future<void> clear() {
    return db.transaction((txn) async {
      await txn.delete('sync_state');
      await txn.delete('sync_import');
      await txn.delete('sync_base');
      await txn.delete('sync_edits');
    });
  }

  Future<void> _insertEdit(
    DatabaseExecutor txn,
    SyncEntity entity,
    String id,
    EntityFields? fields, {
    required String status,
    String? errorCode,
  }) {
    return txn.insert('sync_edits', {
      'edit_id': const Uuid().v4(),
      'entity': entity.name,
      'entity_id': id,
      'fields': fields == null ? null : jsonEncode(fields),
      'status': status,
      'error_code': errorCode,
    });
  }

  /// Refuses [editId] and the later unanswered edits of its entity.
  Future<void> _refuseFrom(
    DatabaseExecutor txn,
    String editId,
    String errorCode,
    Set<String> answered,
  ) async {
    final rows = await txn.query(
      'sync_edits',
      where: 'edit_id = ?',
      whereArgs: [editId],
    );
    if (rows.isEmpty) return;
    final row = rows.first;
    await txn.update(
      'sync_edits',
      {'status': _refused, 'error_code': errorCode},
      where: 'seq = ?',
      whereArgs: [row['seq']],
    );
    final later = await txn.query(
      'sync_edits',
      columns: ['seq', 'edit_id'],
      where: 'entity = ? AND entity_id = ? AND seq > ? AND status = ?',
      whereArgs: [row['entity'], row['entity_id'], row['seq'], _pending],
    );
    for (final dependent in later) {
      if (answered.contains(dependent['edit_id'])) continue;
      await txn.update(
        'sync_edits',
        {'status': _refused, 'error_code': errorCode},
        where: 'seq = ?',
        whereArgs: [dependent['seq']],
      );
    }
  }

  Future<void> _deleteRefused(DatabaseExecutor txn, _Key key) {
    return txn.delete(
      'sync_edits',
      where: 'entity = ? AND entity_id = ? AND status = ?',
      whereArgs: [key.$1.name, key.$2, _refused],
    );
  }

  /// Deletes acknowledged edits contained in [revision]; returns their
  /// entities.
  Future<Set<_Key>> _retireAcked(DatabaseExecutor txn, int revision) async {
    final rows = await txn.query(
      'sync_edits',
      columns: ['entity', 'entity_id'],
      where: 'status = ? AND ack_revision <= ?',
      whereArgs: [_acked, revision],
    );
    await txn.delete(
      'sync_edits',
      where: 'status = ? AND ack_revision <= ?',
      whereArgs: [_acked, revision],
    );
    return {
      for (final row in rows)
        (SyncEntity.fromName(row['entity']), row['entity_id'] as String),
    };
  }

  Future<Set<_Key>> _editedKeys(DatabaseExecutor txn) async {
    final rows = await txn.query(
      'sync_edits',
      columns: ['entity', 'entity_id'],
      distinct: true,
    );
    return {
      for (final row in rows)
        (SyncEntity.fromName(row['entity']), row['entity_id'] as String),
    };
  }

  Future<void> _setRevision(DatabaseExecutor txn, int revision) {
    return txn.insert('sync_state', {
      'id': 1,
      'revision': revision,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _writeBase(DatabaseExecutor txn, _Key key, EntityFields fields) {
    return txn.insert('sync_base', {
      'entity': key.$1.name,
      'id': key.$2,
      'fields': jsonEncode(fields),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<EntityFields?> _baseFields(DatabaseExecutor txn, _Key key) async {
    final rows = await txn.query(
      'sync_base',
      columns: ['fields'],
      where: 'entity = ? AND id = ?',
      whereArgs: [key.$1.name, key.$2],
    );
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['fields'] as String) as EntityFields;
  }

  /// The installed entity with every local edit applied, or `null`.
  Future<EntityFields?> _overlaid(DatabaseExecutor txn, _Key key) async {
    EntityFields? state = await _baseFields(txn, key);
    final edits = await txn.query(
      'sync_edits',
      columns: ['fields'],
      where: 'entity = ? AND entity_id = ?',
      whereArgs: [key.$1.name, key.$2],
      orderBy: 'seq',
    );
    for (final edit in edits) {
      final raw = edit['fields'] as String?;
      if (raw == null) {
        state = null;
        continue;
      }
      final fields = jsonDecode(raw) as EntityFields;
      if (state != null) {
        state.addAll(fields);
      } else if (key.$1.fields.every(fields.containsKey)) {
        // A creation; a partial update of a missing entity changes nothing.
        state = Map.of(fields);
      }
    }
    return state;
  }

  /// Rewrites one displayed row from installed data and local edits.
  Future<void> _recompute(DatabaseExecutor txn, _Key key) async {
    final (entity, id) = key;
    final table = _tableOf(entity);
    final fields = await _overlaid(txn, key);
    final existing = await txn.query(
      table,
      columns: ['id'],
      where: 'LOWER(id) = ?',
      whereArgs: [id],
    );

    if (fields == null) {
      await txn.delete(table, where: 'LOWER(id) = ?', whereArgs: [id]);
      return;
    }
    final columns = _columnsOf(entity, fields);
    if (existing.isEmpty) {
      await txn.insert(table, {
        'id': id,
        ...columns,
        if (entity == SyncEntity.card) 'usage_count': 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      });
    } else {
      await txn.update(
        table,
        columns,
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    }
  }

  static QueuedEdit _readEdit(Map<String, Object?> row) {
    final raw = row['fields'] as String?;
    return QueuedEdit(
      editId: row['edit_id'] as String,
      entity: SyncEntity.fromName(row['entity']),
      entityId: row['entity_id'] as String,
      fields: raw == null ? null : jsonDecode(raw) as EntityFields,
    );
  }

  /// The synced fields of a displayed row.
  static EntityFields _fieldsOfRow(
    SyncEntity entity,
    Map<String, Object?> row,
  ) {
    switch (entity) {
      case SyncEntity.card:
        final card = LoyaltyCard.fromMap(row);
        return {
          'name': card.name,
          'barcode': card.barcode,
          'barcodeFormat': barcodeFormatToId(card.barcodeFormat),
          'color': card.color.toARGB32(),
        };
      case SyncEntity.item:
        final item = ShoppingItem.fromMap(row);
        return {
          'name': item.name,
          'completedAt': item.completedAt?.millisecondsSinceEpoch,
        };
    }
  }

  static String _tableOf(SyncEntity entity) => switch (entity) {
    SyncEntity.card => 'loyalty_cards',
    SyncEntity.item => 'shopping_items',
  };

  static Map<String, Object?> _columnsOf(
    SyncEntity entity,
    EntityFields fields,
  ) => switch (entity) {
    SyncEntity.card => {
      'name': fields['name'],
      'barcode': fields['barcode'],
      'barcode_format':
          barcodeFormatFromId(fields['barcodeFormat'] as String).rawValue,
      'color': fields['color'],
    },
    SyncEntity.item => {
      'name': fields['name'],
      'completed_at': fields['completedAt'],
    },
  };
}
