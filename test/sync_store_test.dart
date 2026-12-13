import 'dart:convert';
import 'dart:io';

import 'package:cardea/data/models/backup_data.model.dart';
import 'package:cardea/data/models/loyalty_card.model.dart';
import 'package:cardea/data/models/shopping_item.model.dart';
import 'package:cardea/data/repositories/loyalty_card.repository.dart';
import 'package:cardea/data/repositories/shopping_item.repository.dart';
import 'package:cardea/data/services/database.service.dart';
import 'package:cardea/data/services/shared_prefs.service.dart';
import 'package:cardea/data/sync/barcode_format_codec.dart';
import 'package:cardea/data/sync/first_sync.dart';
import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/data/sync/sync_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart' show BarcodeFormat;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const milkId = '0d6f1c0e-2c1b-4b6f-8f0a-0d2a7b9b1c33';
const breadId = 'bc13730f-905f-4547-bf5d-13eceab660fe';
const coopId = 'c7087669-e385-494a-b1d3-68defcf054a5';

EntityFields milk({String name = 'Milk', int? completedAt}) => {
  'name': name,
  'completedAt': completedAt,
};

EntityFields coop({String name = 'Coop'}) => {
  'name': name,
  'barcode': '0029000123',
  'barcodeFormat': 'ean13',
  'color': 4280391411,
};

SyncSnapshot snapshot(
  int revision, {
  Map<String, EntityFields> cards = const {},
  Map<String, EntityFields> items = const {},
}) => SyncSnapshot(revision: revision, cards: cards, items: items);

SyncChangeEvent event(int revision, List<SyncChange> changes) =>
    SyncChangeEvent(revision: revision, changes: changes);

SyncChange itemChange(String id, [EntityFields? fields]) =>
    SyncChange(entity: SyncEntity.item, id: id, fields: fields);

EditResults results(int revision, List<(String, EditStatus, String?)> list) =>
    EditResults(
      revision: revision,
      results: [
        for (final (editId, status, code) in list)
          EditResult(editId: editId, status: status, errorCode: code),
      ],
    );

ShoppingItem item(String id, String name, {DateTime? completedAt}) =>
    ShoppingItem(id: id, name: name, completedAt: completedAt);

LoyaltyCard card(String id, String name, {int usageCount = 0}) => LoyaltyCard(
  id: id,
  name: name,
  barcode: '0029000123',
  barcodeFormat: BarcodeFormat.ean13,
  color: const Color(0xFF2196F3),
  usageCount: usageCount,
);

void main() {
  late Database db;
  late SyncStore store;
  late ShoppingItemRepository items;
  late LoyaltyCardRepository cards;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    db = await DatabaseService.open(inMemoryDatabasePath);
    store = SyncStore(db);
    items = ShoppingItemRepository(db: db, sync: store);
    cards = LoyaltyCardRepository(SharedPreferencesService(), db, sync: store);
  });

  tearDown(() => db.close());

  Future<List<String>> itemNames() async =>
      (await items.getAll()).map((item) => item.name).toList()..sort();

  Future<ShoppingItem> itemById(String id) async =>
      (await items.getAll()).singleWhere((item) => item.id == id);

  group('database upgrade', () {
    test(
      'v3 upgrade preserves the installed revision and pending edits',
      () async {
        final dir = await Directory.systemTemp.createTemp('cardea_v3');
        addTearDown(() => dir.delete(recursive: true));
        final path = '${dir.path}/old.db';
        final old = await DatabaseService.open(path);
        final previous = SyncStore(old);
        await previous.installSnapshot(snapshot(7));
        await ShoppingItemRepository(
          db: old,
          sync: previous,
        ).create(item(milkId, 'Milk'));
        final edit = (await previous.pendingEdits()).single;
        await old.execute('DROP TABLE sync_import');
        await old.setVersion(3);
        await old.close();

        final upgraded = await DatabaseService.open(path);
        addTearDown(upgraded.close);
        final current = SyncStore(upgraded);
        expect(await current.installedRevision(), 7);
        expect((await current.pendingEdits()).single.editId, edit.editId);
        expect(await current.pendingImports(), isEmpty);
      },
    );

    test('v2 data survives the upgrade to v4', () async {
      final dir = await Directory.systemTemp.createTemp('cardea_db');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/myapp.db';

      final old = await openDatabase(
        path,
        version: 2,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE loyalty_cards (id TEXT PRIMARY KEY, name TEXT, barcode TEXT, barcode_format INTEGER, color NUMBER, usage_count INTEGER, updated_at INTEGER)',
          );
          await db.execute(
            'CREATE TABLE shopping_items (id TEXT PRIMARY KEY, name TEXT, updated_at INTEGER, completed_at INTEGER)',
          );
        },
      );
      await old.insert('loyalty_cards', card(coopId, 'Coop').toMap());
      await old.insert('shopping_items', item(milkId, 'Milk').toMap());
      await old.close();

      final upgraded = await DatabaseService.open(path);
      addTearDown(upgraded.close);
      expect(await upgraded.getVersion(), 4);
      expect(await upgraded.query('sync_import'), isEmpty);
      expect(await upgraded.query('loyalty_cards'), hasLength(1));
      expect(await upgraded.query('shopping_items'), hasLength(1));
      expect(await upgraded.query('sync_edits'), isEmpty);
      expect(await SyncStore(upgraded).installedRevision(), isNull);
    });
  });

  group('backup restore', () {
    test(
      'an unlinked partial restore clears only the included collection',
      () async {
        await cards.create(card(coopId, 'Coop'));
        await items.create(item(milkId, 'Milk'));
        await store.restoreBackup(
          const BackupData(loyaltyCards: []),
          linked: false,
        );
        expect(await cards.getAll(), isEmpty);
        expect(await itemNames(), ['Milk']);
        expect(await store.pendingImports(), isEmpty);
        expect(await store.pendingEdits(), isEmpty);
      },
    );

    test(
      'a failed second collection rolls back data, queue and markers',
      () async {
        await store.installSnapshot(snapshot(1, cards: {coopId: coop()}));
        await items.create(item(milkId, 'Milk'));
        final edit = (await store.pendingEdits()).single;
        await db.execute(
          "CREATE TRIGGER fail_import BEFORE INSERT ON shopping_items BEGIN SELECT RAISE(ABORT, 'fail'); END",
        );
        await expectLater(
          store.restoreBackup(
            BackupData(
              loyaltyCards: [],
              shoppingItems: [item(breadId, 'Bread')],
            ),
            linked: true,
          ),
          throwsA(isA<DatabaseException>()),
        );
        expect((await cards.getAll()).single.name, 'Coop');
        expect(await itemNames(), ['Milk']);
        expect(await store.pendingImports(), isEmpty);
        expect((await store.pendingEdits()).single.editId, edit.editId);
      },
    );

    test(
      'restoring cards preserves unrelated pending and refused work',
      () async {
        await store.installSnapshot(snapshot(1, cards: {coopId: coop()}));
        await items.create(item(milkId, 'Milk'));
        await items.create(item(breadId, 'Bread'));
        final edits = await store.pendingEdits();
        await store.refuse([edits.first.editId], 'storage_limit_reached');
        const backup = BackupData(loyaltyCards: []);
        expect(await store.unsentCollections(), {SyncEntity.item});
        await cards.delete(coopId);
        expect(await store.unsentCollections(), {
          SyncEntity.item,
          SyncEntity.card,
        });
        await store.restoreBackup(backup, linked: true);
        expect(await store.pendingImports(), {SyncEntity.card});
        await store.installSnapshot(snapshot(2, cards: {coopId: coop()}));
        expect(await cards.getAll(), isEmpty);
        await store.completeFirstSync(snapshot(2, cards: {coopId: coop()}), {
          SyncEntity.card: const FirstSyncPlan(),
        }, expectedLocal: await store.reviewData());
        expect((await cards.getAll()).single.name, 'Coop');
        expect(await itemNames(), ['Bread', 'Milk']);
        expect((await store.pendingEdits()).single.editId, edits.last.editId);
        expect((await store.refusedWork()).single.id, milkId);
        expect(await store.pendingImports(), isEmpty);
      },
    );

    test(
      'only confirmed card drafts are queued and keep local usage counts',
      () async {
        final household = snapshot(1, cards: {coopId: coop()});
        await store.installSnapshot(household);
        await store.restoreBackup(
          BackupData(loyaltyCards: [card(coopId, 'Old', usageCount: 7)]),
          linked: true,
        );
        expect(await store.pendingEdits(), isEmpty);
        await store.completeFirstSync(household, {
          SyncEntity.card: FirstSyncPlan(
            import: {coopId},
            drafts: {coopId: coop(name: 'New')},
          ),
        }, expectedLocal: await store.reviewData());
        final change = (await store.pendingEdits()).single;
        expect(change.entityId, isNot(coopId));
        expect(change.fields!['name'], 'New');
        final rows = await cards.getAll();
        expect(rows.singleWhere((c) => c.id == coopId).name, 'Coop');
        expect(rows.singleWhere((c) => c.name == 'New').usageCount, 7);
      },
    );

    test('matched items with swapped IDs can be reconciled', () async {
      final household = snapshot(
        1,
        items: {milkId: milk(), breadId: milk(name: 'Bread')},
      );
      await store.installSnapshot(household);
      await store.restoreBackup(
        BackupData(
          shoppingItems: [item(milkId, 'Bread'), item(breadId, 'Milk')],
        ),
        linked: true,
      );
      final local = await store.localEntities(SyncEntity.item);
      await store.completeFirstSync(household, {
        SyncEntity.item: planItems(
          local,
          household.items,
          FirstSyncChoice.merge,
        ),
      }, expectedLocal: await store.reviewData());
      expect((await itemById(milkId)).name, 'Milk');
      expect((await itemById(breadId)).name, 'Bread');
      expect(await store.pendingEdits(), isEmpty);
    });

    test(
      'review survives reopening, and unlink keeps the local import',
      () async {
        final dir = await Directory.systemTemp.createTemp('cardea_import');
        addTearDown(() => dir.delete(recursive: true));
        final path = '${dir.path}/test.db';
        final first = await DatabaseService.open(path);
        final initial = SyncStore(first);
        await initial.installSnapshot(snapshot(1, items: {milkId: milk()}));
        await initial.restoreBackup(
          BackupData(shoppingItems: [item(breadId, 'Bread')]),
          linked: true,
        );
        await first.close();
        final reopened = await DatabaseService.open(path);
        addTearDown(reopened.close);
        final restored = SyncStore(reopened);
        expect(await restored.pendingImports(), {SyncEntity.item});
        await restored.installSnapshot(snapshot(2, items: {milkId: milk()}));
        await restored.clear();
        expect(await restored.pendingImports(), isEmpty);
        expect((await restored.localEntities(SyncEntity.item)).keys, [breadId]);
      },
    );
  });

  group('barcode formats', () {
    test('map to Cardea identifiers and back', () {
      for (final format in BarcodeFormat.values) {
        if (format == BarcodeFormat.all) continue;
        final id = barcodeFormatToId(format);
        // ignore: deprecated_member_use
        if (format == BarcodeFormat.itf) {
          expect(id, 'itf14');
          continue;
        }
        expect(barcodeFormatFromId(id), format, reason: id);
      }
      expect(barcodeFormatToId(BarcodeFormat.ean13), 'ean13');
      expect(barcodeFormatToId(BarcodeFormat.upcA), 'upcA');
      expect(barcodeFormatFromId('future'), BarcodeFormat.unknown);
    });
  });

  group('batchEdits', () {
    QueuedEdit edit(int i, {String name = 'x'}) => QueuedEdit(
      editId: 'e$i',
      entity: SyncEntity.item,
      entityId: 'id$i',
      fields: {'name': name},
    );

    int bodyBytes(List<QueuedEdit> batch) =>
        utf8
            .encode(
              jsonEncode({
                'edits': batch.map((edit) => edit.toJson()).toList(),
              }),
            )
            .length;

    test('respects the edit count and keeps order', () {
      final edits = List.generate(5, edit);
      final split = batchEdits(edits, maxEdits: 2, maxBytes: 1 << 20);
      expect(split.batches.map((b) => b.map((e) => e.editId)), [
        ['e0', 'e1'],
        ['e2', 'e3'],
        ['e4'],
      ]);
      expect(split.tooLarge, isEmpty);
    });

    test('fits the whole serialized body within the byte limit', () {
      final edits = List.generate(7, (i) => edit(i, name: 'é' * 10));
      final limit = bodyBytes(edits.sublist(0, 3));
      final split = batchEdits(edits, maxEdits: 500, maxBytes: limit);
      expect(split.batches.first, hasLength(3));
      for (final batch in split.batches) {
        expect(bodyBytes(batch), lessThanOrEqualTo(limit));
      }
      expect(split.batches.expand((b) => b), edits);
    });

    test('sets aside an edit too large for any request', () {
      final big = edit(1, name: 'x' * 500);
      final split = batchEdits(
        [edit(0), big, edit(2)],
        maxEdits: 500,
        maxBytes: 200,
      );
      expect(split.tooLarge, [big]);
      expect(split.batches.expand((b) => b).map((e) => e.editId), ['e0', 'e2']);
    });
  });

  group('parsing', () {
    test('reads snapshots, live events and edit results', () {
      final state = SyncSnapshot.fromJson({
        'revision': 57,
        'cards': [
          {'id': coopId.toUpperCase(), ...coop(), 'extra': 1},
        ],
        'items': [
          {'id': milkId, ...milk()},
        ],
      });
      expect(state.revision, 57);
      expect(state.cards[coopId], coop());
      expect(state.items[milkId], milk());

      final changed = SyncChangeEvent.fromJson({
        'type': 'changed',
        'revision': 58,
        'changes': [
          {
            'entity': 'item',
            'op': 'upsert',
            'data': {'id': milkId, ...milk(completedAt: 5)},
          },
          {'entity': 'card', 'op': 'delete', 'id': coopId},
        ],
      });
      expect(changed.changes.first.fields, milk(completedAt: 5));
      expect(changed.changes.last.fields, isNull);

      final answer = EditResults.fromJson({
        'revision': 58,
        'results': [
          {'editId': 'A', 'status': 'applied'},
          {
            'editId': 'b',
            'status': 'rejected',
            'error': {'code': 'storage_limit_reached', 'message': '…'},
          },
        ],
      });
      expect(answer.results.first.editId, 'a');
      expect(answer.results.last.errorCode, 'storage_limit_reached');
    });

    test('rejects incomplete entities', () {
      expect(
        () => SyncSnapshot.fromJson({
          'revision': 1,
          'cards': [
            {'id': coopId, 'name': 'Coop'},
          ],
          'items': [],
        }),
        throwsFormatException,
      );
    });
  });

  group('queueing local changes', () {
    test('nothing is queued while sync is off', () async {
      await items.create(item(milkId, 'Milk'));
      expect(await store.pendingEdits(), isEmpty);
    });

    test('creations send every field, updates only changed ones', () async {
      await store.installSnapshot(snapshot(0));

      final created = card(coopId, 'Coop');
      await cards.create(created);
      await cards.update(card(coopId, 'Coop', usageCount: 3));
      await cards.update(card(coopId, 'Coop Italia', usageCount: 3));
      await cards.delete(coopId);

      final edits = await store.pendingEdits();
      expect(edits.map((e) => e.fields), [
        coop(),
        {'name': 'Coop Italia'},
        null,
      ]);
      expect(edits.map((e) => e.entityId).toSet(), {coopId});
      expect(edits.map((e) => e.editId).toSet(), hasLength(3));
    });

    test('a replacing import queues the difference', () async {
      await store.installSnapshot(snapshot(1, items: {milkId: milk()}));

      await items.setAll([
        item(milkId, 'Milk'),
        item(breadId, 'Bread', completedAt: DateTime(2026)),
      ]);

      final edits = await store.pendingEdits();
      expect(edits, hasLength(1));
      expect(edits.single.entityId, breadId);
      expect(edits.single.fields, {
        'name': 'Bread',
        'completedAt': DateTime(2026).millisecondsSinceEpoch,
      });
    });
  });

  group('installing server data', () {
    test('a snapshot keeps pending edits and usage counts', () async {
      await store.installSnapshot(
        snapshot(1, cards: {coopId: coop()}, items: {milkId: milk()}),
      );
      await cards.update(card(coopId, 'Coop', usageCount: 7));
      await items.update(item(milkId, 'Whole milk'));

      await store.installSnapshot(
        snapshot(
          2,
          cards: {coopId: coop()},
          items: {milkId: milk(completedAt: 99)},
        ),
      );

      final milkNow = await itemById(milkId);
      expect(milkNow.name, 'Whole milk');
      expect(milkNow.completedAt?.millisecondsSinceEpoch, 99);
      expect((await cards.getAll()).single.usageCount, 7);
      expect(await store.installedRevision(), 2);
    });

    test('a snapshot removes data that is neither on the server nor '
        'local work', () async {
      await store.installSnapshot(snapshot(1, items: {milkId: milk()}));
      await items.create(item(breadId, 'Bread'));

      await store.installSnapshot(snapshot(2));

      expect(await itemNames(), ['Bread']);
    });

    test('an acknowledged edit stays until its revision is installed, '
        'then the household wins', () async {
      await store.installSnapshot(snapshot(4, items: {milkId: milk()}));
      await items.update(item(milkId, 'Oat milk'));
      final edit = (await store.pendingEdits()).single;

      await store.applyResults(
        results(5, [(edit.editId, EditStatus.applied, null)]),
      );
      expect(await store.pendingEdits(), isEmpty);
      expect(await itemNames(), ['Oat milk']);

      expect(
        await store.applyChangeEvent(
          event(5, [itemChange(milkId, milk(name: 'Oat milk'))]),
        ),
        isTrue,
      );
      expect(
        await store.applyChangeEvent(
          event(6, [itemChange(milkId, milk(name: 'Soy milk'))]),
        ),
        isTrue,
      );
      expect(await itemNames(), ['Soy milk']);
    });

    test('events that arrive before the acknowledgement', () async {
      await store.installSnapshot(snapshot(4, items: {milkId: milk()}));
      await items.update(item(milkId, 'Oat milk'));
      final edit = (await store.pendingEdits()).single;

      await store.applyChangeEvent(
        event(5, [itemChange(milkId, milk(name: 'Oat milk'))]),
      );
      await store.applyChangeEvent(
        event(6, [itemChange(milkId, milk(name: 'Soy milk'))]),
      );
      // Still pending, so the local edit shows.
      expect(await itemNames(), ['Oat milk']);

      await store.applyResults(
        results(5, [(edit.editId, EditStatus.applied, null)]),
      );
      expect(await itemNames(), ['Soy milk']);
    });

    test('gaps need a snapshot and old revisions are ignored', () async {
      await store.installSnapshot(snapshot(6, items: {milkId: milk()}));

      expect(
        await store.applyChangeEvent(event(8, [itemChange(milkId)])),
        isFalse,
      );
      expect(
        await store.applyChangeEvent(event(5, [itemChange(milkId)])),
        isTrue,
      );
      expect(await itemNames(), ['Milk']);
      expect(await store.installedRevision(), 6);

      expect(
        await store.applyChangeEvent(event(7, [itemChange(milkId)])),
        isTrue,
      );
      expect(await itemNames(), isEmpty);
    });

    test('a live event without installed data needs a snapshot', () async {
      expect(await store.applyChangeEvent(event(1, [])), isFalse);
    });

    test('an older snapshot after a restore sends lost edits again', () async {
      await store.installSnapshot(snapshot(9, items: {milkId: milk()}));
      await items.update(item(milkId, 'Oat milk'));
      final edit = (await store.pendingEdits()).single;
      await store.applyResults(
        results(10, [(edit.editId, EditStatus.applied, null)]),
      );

      await store.installSnapshot(snapshot(3, items: {milkId: milk()}));

      final resent = (await store.pendingEdits()).single;
      expect(resent.fields, {'name': 'Oat milk'});
      expect(resent.editId, isNot(edit.editId));
      expect(await itemNames(), ['Oat milk']);
      expect(await store.installedRevision(), 3);
    });
  });

  group('server outcomes', () {
    test('a server deletion wins over local edits', () async {
      await store.installSnapshot(snapshot(1, items: {milkId: milk()}));
      await items.update(item(milkId, 'Oat milk'));
      final edit = (await store.pendingEdits()).single;

      await store.applyResults(
        results(1, [(edit.editId, EditStatus.ignored, null)]),
      );

      expect(await itemNames(), isEmpty);
      expect(await store.pendingEdits(), isEmpty);
    });

    test('refused work stays visible with its later changes', () async {
      await store.installSnapshot(snapshot(1));
      await items.create(item(breadId, 'Bread'));
      final creation = (await store.pendingEdits()).single;

      await store.applyResults(
        results(1, [
          (creation.editId, EditStatus.rejected, 'storage_limit_reached'),
        ]),
      );
      await items.update(item(breadId, 'Rye bread'));

      expect(await store.pendingEdits(), isEmpty);
      expect(await itemNames(), ['Rye bread']);
      final refusal = (await store.refusedWork()).single;
      expect(refusal.id, breadId);
      expect(refusal.code, 'storage_limit_reached');
      expect(refusal.name, 'Rye bread');
      expect(refusal.household, isNull);
      // A snapshot does not remove it.
      await store.installSnapshot(snapshot(2));
      expect(await itemNames(), ['Rye bread']);

      expect(await store.resolveRefused(refusal, retry: true), isTrue);
      final retry = (await store.pendingEdits()).single;
      expect(retry.fields, milk(name: 'Rye bread'));
      expect(retry.editId, isNot(creation.editId));
      expect(await store.refusedWork(), isEmpty);
    });

    test('discarding refused work restores the household version', () async {
      await store.installSnapshot(snapshot(1, items: {milkId: milk()}));
      await items.update(item(milkId, 'x' * 300));
      final edit = (await store.pendingEdits()).single;
      await store.applyResults(
        results(1, [(edit.editId, EditStatus.rejected, 'invalid_request')]),
      );

      expect(
        await store.resolveRefused(
          (await store.refusedWork()).single,
          retry: false,
        ),
        isTrue,
      );

      expect(await itemNames(), ['Milk']);
      expect(await store.refusedWork(), isEmpty);
    });

    test(
      'a later correction invalidates a request to delete the only copy',
      () async {
        await store.installSnapshot(snapshot(1));
        await items.create(item(breadId, 'Bread'));
        await store.refuse([
          (await store.pendingEdits()).single.editId,
        ], 'storage_limit_reached');
        final old = (await store.refusedWork()).single;
        await items.update(item(breadId, 'Rye'));
        expect(await store.resolveRefused(old, retry: false), isFalse);
        expect(await itemNames(), ['Rye']);
        final latest = (await store.refusedWork()).single;
        expect(await store.resolveRefused(latest, retry: false), isTrue);
        expect(await itemNames(), isEmpty);
        expect(await store.hasOutstandingEdits(), isFalse);
      },
    );

    test(
      'retry only sends corrected fields, keeping other household changes',
      () async {
        await store.installSnapshot(snapshot(1, items: {milkId: milk()}));
        await items.update(item(milkId, 'Oat'));
        await store.refuse([
          (await store.pendingEdits()).single.editId,
        ], 'invalid_request');
        await items.update(item(milkId, 'Oat milk'));
        await store.applyChangeEvent(
          event(2, [itemChange(milkId, milk(completedAt: 123))]),
        );
        final change = (await store.refusedWork()).single;
        expect(await store.resolveRefused(change, retry: true), isTrue);
        expect((await store.pendingEdits()).single.fields, {
          'name': 'Oat milk',
        });
        expect(
          (await itemById(milkId)).completedAt?.millisecondsSinceEpoch,
          123,
        );
      },
    );

    for (final retry in [false, true]) {
      test(
        'refused deletion survives reopening before ${retry ? 'retry' : 'restore'}',
        () async {
          final dir = await Directory.systemTemp.createTemp('cardea_refused');
          addTearDown(() => dir.delete(recursive: true));
          final path = '${dir.path}/test.db';
          final first = await DatabaseService.open(path);
          final initial = SyncStore(first);
          await initial.installSnapshot(snapshot(1, items: {milkId: milk()}));
          await ShoppingItemRepository(db: first, sync: initial).delete(milkId);
          final editId = (await initial.pendingEdits()).single.editId;
          await initial.refuse([editId], 'invalid_request');
          await first.close();
          final reopened = await DatabaseService.open(path);
          addTearDown(reopened.close);
          final restored = SyncStore(reopened);
          final change = (await restored.refusedWork()).single;
          expect(change.name, 'Milk');
          expect(change.isDeletion, isTrue);
          expect(await restored.resolveRefused(change, retry: retry), isTrue);
          expect(await restored.refusedWork(), isEmpty);
          final local = await restored.localEntities(SyncEntity.item);
          if (retry) {
            expect(local, isEmpty);
            final next = (await restored.pendingEdits()).single;
            expect(next.editId, isNot(editId));
            expect(next.fields, isNull);
          } else {
            expect(local[milkId], milk());
            expect(await restored.hasOutstandingEdits(), isFalse);
          }
        },
      );
    }

    for (final live in [false, true]) {
      test(
        'a household deletion preserves a refused card after ${live ? 'live update' : 'reconnect'}',
        () async {
          await store.installSnapshot(snapshot(1, cards: {coopId: coop()}));
          await cards.update(card(coopId, 'Local', usageCount: 7));
          await store.refuse([
            (await store.pendingEdits()).single.editId,
          ], 'invalid_request');
          final previous = (await store.refusedWork()).single;
          if (live) {
            await store.applyChangeEvent(
              event(2, [
                SyncChange(entity: SyncEntity.card, id: coopId, fields: null),
              ]),
            );
          } else {
            await store.installSnapshot(snapshot(2));
          }
          expect(await store.resolveRefused(previous, retry: false), isFalse);
          final copy = (await store.refusedWork()).single;
          expect(copy.name, 'Local');
          expect(copy.household, isNull);
          expect(copy.canRetry, isFalse);
          expect(await store.resolveRefused(copy, retry: true), isFalse);
          await store.installSnapshot(snapshot(3));
          expect(await store.pendingEdits(), isEmpty);
          final local = (await cards.getAll()).single;
          expect(local.barcode, '0029000123');
          expect(local.usageCount, 7);
          expect(await store.resolveRefused(copy, retry: false), isTrue);
          expect(await cards.getAll(), isEmpty);
        },
      );
    }

    test('an edit too large to send is refused with its dependents', () async {
      await store.installSnapshot(snapshot(1, items: {milkId: milk()}));
      await items.update(item(milkId, 'Oat milk'));
      await items.update(item(milkId, 'Soy milk'));
      final first = (await store.pendingEdits()).first;

      await store.refuse([first.editId], 'payload_too_large');

      expect(await store.pendingEdits(), isEmpty);
      expect(await itemNames(), ['Soy milk']);
    });
  });

  test('leaving the household keeps local data and stops queueing', () async {
    await store.installSnapshot(snapshot(1, items: {milkId: milk()}));
    await items.create(item(breadId, 'Bread'));

    await store.clear();
    await items.update(item(breadId, 'Rye bread'));

    expect(await store.installedRevision(), isNull);
    expect(await store.pendingEdits(), isEmpty);
    expect(await itemNames(), ['Milk', 'Rye bread']);
  });
}
