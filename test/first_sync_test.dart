import 'package:cardea/data/models/loyalty_card.model.dart';
import 'package:cardea/data/models/shopping_item.model.dart';
import 'package:cardea/data/repositories/loyalty_card.repository.dart';
import 'package:cardea/data/repositories/shopping_item.repository.dart';
import 'package:cardea/data/services/database.service.dart';
import 'package:cardea/data/services/shared_prefs.service.dart';
import 'package:cardea/data/sync/first_sync.dart';
import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/data/sync/sync_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart' show BarcodeFormat;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

EntityFields item(String name, {int? completedAt}) => {
  'name': name,
  'completedAt': completedAt,
};

EntityFields card(
  String name, {
  String barcode = '123',
  String format = 'ean13',
  int color = 0xFF000000,
}) => {
  'name': name,
  'barcode': barcode,
  'barcodeFormat': format,
  'color': color,
};

void main() {
  test('names compare ignoring case and extra whitespace', () {
    expect(normalizeName('  Oat   Milk '), normalizeName('oat milk'));
    expect(normalizeName('Milk'), isNot(normalizeName('Milk 2')));
  });

  group('planItems', () {
    test('matches by name and keeps the household entry', () {
      final plan = planItems(
        {'l1': item(' MILK '), 'l2': item('Bread', completedAt: 5)},
        {'h1': item('Milk')},
        FirstSyncChoice.merge,
      );
      expect(plan.keep, {'l1': 'h1'});
      // Completed items are imported too, for reuse.
      expect(plan.import, {'l2'});
      expect(plan.edits, isEmpty);
    });

    test('an item still needed on either side stays needed', () {
      final neededHere = planItems(
        {'l1': item('Milk')},
        {'h1': item('Milk', completedAt: 5)},
        FirstSyncChoice.merge,
      );
      expect(neededHere.edits, {
        'h1': {'completedAt': null},
      });

      final neededThere = planItems(
        {'l1': item('Milk', completedAt: 5)},
        {'h1': item('Milk')},
        FirstSyncChoice.merge,
      );
      expect(neededThere.edits, isEmpty);
    });

    test('using household data imports and changes nothing', () {
      final plan = planItems(
        {'l1': item('Milk'), 'l2': item('Bread')},
        {'h1': item('Milk', completedAt: 5)},
        FirstSyncChoice.household,
      );
      expect(plan.keep, {'l1': 'h1'});
      expect(plan.import, isEmpty);
      expect(plan.edits, isEmpty);
      expect(plan.removed(['l1', 'l2']), {'l2'});
    });
  });

  group('cards', () {
    final household = {
      'h1': card('Coop', color: 0xFFFF0000),
      'h2': card('Conad', barcode: '999'),
    };

    test('sorts local cards into exact, unrelated and conflicts', () {
      final analysis = analyzeCards({
        'l1': card(' coop '),
        'l2': card('Esselunga', barcode: '555'),
        'l3': card('Conad', barcode: '777'),
        'l4': card('My Coop', barcode: '999'),
        'h1': card('Coop renamed', barcode: '000'),
      }, household);

      expect(analysis.exact, {'l1': 'h1'});
      expect(analysis.unrelated, {'l2'});
      final conflicts = {
        for (final c in analysis.conflicts) c.localId: c.household.keys.toSet(),
      };
      // Same name, other barcode; same barcode, other name; same ID.
      expect(conflicts, {
        'l3': {'h2'},
        'l4': {'h2'},
        'h1': {'h1'},
      });
    });

    test('the same barcode in another format is unrelated', () {
      final analysis = analyzeCards({
        'l1': card('Other', barcode: '123', format: 'qrCode'),
      }, household);
      expect(analysis.unrelated, {'l1'});
    });

    test('merging follows the decisions; household data keeps exact '
        'matches only', () {
      final analysis = analyzeCards({
        'l1': card('Coop'),
        'l2': card('Esselunga', barcode: '555'),
        'l3': card('Conad', barcode: '777'),
        'l4': card('My Coop', barcode: '999'),
      }, household);

      final merged = planCards(analysis, FirstSyncChoice.merge, {
        'l3': ConflictDecision.add,
        'l4': ConflictDecision.discard,
      });
      expect(merged.keep, {'l1': 'h1'});
      expect(merged.import, {'l2', 'l3'});
      expect(merged.edits, isEmpty);

      final householdOnly = planCards(
        analysis,
        FirstSyncChoice.household,
        const {},
      );
      expect(householdOnly.keep, {'l1': 'h1'});
      expect(householdOnly.import, isEmpty);
      expect(householdOnly.removed(['l1', 'l2', 'l3', 'l4']), {
        'l2',
        'l3',
        'l4',
      });
    });
  });

  group('SyncStore.completeFirstSync', () {
    late Database db;
    late SyncStore store;

    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfiNoIsolate;
    });

    setUp(() async {
      db = await DatabaseService.open(inMemoryDatabasePath);
      store = SyncStore(db);
    });

    tearDown(() => db.close());

    test('applies the plan, keeps usage counts and queues uploads', () async {
      final cards = LoyaltyCardRepository(SharedPreferencesService(), db);
      final items = ShoppingItemRepository(db: db);
      for (final (id, name) in [('l1', 'Coop'), ('l2', 'Coop copy')]) {
        await cards.create(
          LoyaltyCard(
            id: id,
            name: name,
            barcode: '123',
            barcodeFormat: BarcodeFormat.ean13,
            color: const Color(0xFF000000),
            usageCount: 9,
          ),
        );
      }
      await items.create(ShoppingItem(id: 'i1', name: 'Milk'));
      await items.create(ShoppingItem(id: 'i2', name: 'Bread'));
      await items.create(ShoppingItem(id: 'i3', name: 'Old'));

      const hCoop = 'c7087669-e385-494a-b1d3-68defcf054a5';
      const hMilk = '0d6f1c0e-2c1b-4b6f-8f0a-0d2a7b9b1c33';
      await store.completeFirstSync(
        SyncSnapshot(
          revision: 4,
          cards: {hCoop: card('Coop', color: 0xFFFF0000)},
          items: {hMilk: item('Milk', completedAt: 5)},
        ),
        {
          SyncEntity.card: const FirstSyncPlan(
            keep: {'l1': hCoop, 'l2': hCoop},
          ),
          SyncEntity.item: const FirstSyncPlan(
            keep: {'i1': hMilk},
            import: {'i2'},
            edits: {
              hMilk: {'completedAt': null},
            },
          ),
        },
        expectedLocal: await store.reviewData(),
      );

      final cardRows = await cards.getAll();
      expect(cardRows.single.id, hCoop);
      expect(cardRows.single.usageCount, 9);
      expect(cardRows.single.color, const Color(0xFFFF0000));

      final itemRows = {for (final i in await items.getAll()) i.name: i};
      expect(itemRows.keys.toSet(), {'Milk', 'Bread'});
      expect(itemRows['Milk']!.id, hMilk);
      // The pending edit already shows.
      expect(itemRows['Milk']!.completedAt, isNull);
      expect(itemRows['Bread']!.id, isNot('i2'));

      final pending = await store.pendingEdits();
      expect(pending.map((e) => e.entityId), [itemRows['Bread']!.id, hMilk]);
      expect(pending.map((e) => e.fields), [
        item('Bread'),
        {'completedAt': null},
      ]);
      expect(await store.installedRevision(), 4);
    });
  });
}
