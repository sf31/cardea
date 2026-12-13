import 'sync_models.dart';

/// Original local fields shown in the review, before any staged edits.
typedef FirstSyncLocal = Map<SyncEntity, Map<String, EntityFields>>;

/// The user must review a new snapshot before applying these choices.
class FirstSyncReviewChanged implements Exception {
  const FirstSyncReviewChanged();
}

/// What first sync does with a local collection when joining a household.
enum FirstSyncChoice {
  /// Import local entries the household lacks, as new entries.
  merge,

  /// Keep only the household's entries; local copies are removed.
  household,
}

/// How a local card that resembles household cards is resolved.
enum ConflictDecision { add, discard }

/// First sync for one collection, saved with the household data in one
/// transaction before anything is uploaded.
class FirstSyncPlan {
  /// Local entries matched to a household entry: the local row takes the
  /// household ID and data, keeping local-only values like usage counts.
  final Map<String, String> keep;

  /// Local entries uploaded as new entries under fresh IDs.
  final Set<String> import;

  /// Staged card edits, used only if the local card is imported.
  final Map<String, EntityFields> drafts;

  /// Changes to household entries, by household ID.
  final Map<String, EntityFields> edits;

  const FirstSyncPlan({
    this.keep = const {},
    this.import = const {},
    this.edits = const {},
    this.drafts = const {},
  });

  /// Uploads every local entry, for a household without any.
  factory FirstSyncPlan.uploadAll(Iterable<String> localIds) =>
      FirstSyncPlan(import: localIds.toSet());

  /// Local entries this plan removes from the device.
  Set<String> removed(Iterable<String> localIds) => {
    for (final id in localIds)
      if (!keep.containsKey(id) && !import.contains(id)) id,
  };
}

/// Names compared ignoring case and extra whitespace.
String normalizeName(Object? name) =>
    (name as String).trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// Matches shopping items by name. Matched items keep the household's ID
/// and name; if either copy still needs buying, the result does too.
/// Unmatched local items, including completed ones, are imported when
/// merging.
FirstSyncPlan planItems(
  Map<String, EntityFields> local,
  Map<String, EntityFields> household,
  FirstSyncChoice choice,
) {
  final byName = <String, List<String>>{};
  for (final MapEntry(key: id, value: fields) in household.entries) {
    byName.putIfAbsent(normalizeName(fields['name']), () => []).add(id);
  }

  final keep = <String, String>{};
  final import = <String>{};
  final edits = <String, EntityFields>{};
  for (final MapEntry(key: id, value: fields) in local.entries) {
    final matches = byName[normalizeName(fields['name'])];
    if (matches == null) {
      if (choice == FirstSyncChoice.merge) import.add(id);
      continue;
    }
    keep[id] = matches.first;
    final localNeeded = fields['completedAt'] == null;
    final householdNeeded = matches.any(
      (match) => household[match]!['completedAt'] == null,
    );
    if (choice == FirstSyncChoice.merge && localNeeded && !householdNeeded) {
      edits[matches.first] = {'completedAt': null};
    }
  }
  return FirstSyncPlan(keep: keep, import: import, edits: edits);
}

/// A local card that shares its ID, name, or barcode and format with
/// household cards without matching one exactly.
class CardConflict {
  final String localId;
  final EntityFields local;

  /// The resembling household cards, by ID.
  final Map<String, EntityFields> household;

  const CardConflict({
    required this.localId,
    required this.local,
    required this.household,
  });
}

/// Local cards sorted against the household's.
class CardAnalysis {
  /// Local cards equal to a household card by name, barcode and format.
  final Map<String, String> exact;

  /// Local cards unlike any household card.
  final Set<String> unrelated;

  final List<CardConflict> conflicts;

  const CardAnalysis({
    required this.exact,
    required this.unrelated,
    required this.conflicts,
  });
}

CardAnalysis analyzeCards(
  Map<String, EntityFields> local,
  Map<String, EntityFields> household,
) {
  final exact = <String, String>{};
  final unrelated = <String>{};
  final conflicts = <CardConflict>[];

  bool sameCode(EntityFields a, EntityFields b) =>
      a['barcode'] == b['barcode'] && a['barcodeFormat'] == b['barcodeFormat'];
  bool sameName(EntityFields a, EntityFields b) =>
      normalizeName(a['name']) == normalizeName(b['name']);

  for (final MapEntry(key: id, value: card) in local.entries) {
    final match =
        household.entries
            .where(
              (entry) =>
                  sameName(card, entry.value) && sameCode(card, entry.value),
            )
            .firstOrNull;
    if (match != null) {
      exact[id] = match.key;
      continue;
    }
    final related = {
      for (final MapEntry(key: householdId, value: other) in household.entries)
        if (householdId == id.toLowerCase() ||
            sameName(card, other) ||
            sameCode(card, other))
          householdId: other,
    };
    if (related.isEmpty) {
      unrelated.add(id);
    } else {
      conflicts.add(CardConflict(localId: id, local: card, household: related));
    }
  }
  return CardAnalysis(exact: exact, unrelated: unrelated, conflicts: conflicts);
}

/// Exact matches keep the household card, including its colour. Merging
/// imports unrelated cards and conflicts the user chose to add; the
/// household's cards are never changed.
FirstSyncPlan planCards(
  CardAnalysis analysis,
  FirstSyncChoice choice,
  Map<String, ConflictDecision> decisions, {
  Map<String, EntityFields> drafts = const {},
}) {
  if (choice == FirstSyncChoice.household) {
    return FirstSyncPlan(keep: analysis.exact);
  }
  return FirstSyncPlan(
    keep: analysis.exact,
    drafts: drafts,
    import: {
      ...analysis.unrelated,
      for (final conflict in analysis.conflicts)
        if (decisions[conflict.localId] == ConflictDecision.add)
          conflict.localId,
    },
  );
}
