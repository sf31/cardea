import 'dart:async';

import 'package:cardea/data/models/backup_data.model.dart';
import 'package:cardea/data/models/shopping_item.model.dart';
import 'package:cardea/data/repositories/shopping_item.repository.dart';
import 'package:cardea/data/services/database.service.dart';
import 'package:cardea/data/sync/first_sync.dart';
import 'package:cardea/data/sync/live_connection.dart';
import 'package:cardea/data/sync/sync_api.dart';
import 'package:cardea/data/sync/sync_models.dart';
import 'package:cardea/data/sync/sync_session.dart';
import 'package:cardea/data/sync/sync_store.dart';
import 'package:cardea/ui/sync/sync_account.viewmodel.dart';
import 'package:cardea/ui/sync/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/sync_fakes.dart';

const milkId = '0d6f1c0e-2c1b-4b6f-8f0a-0d2a7b9b1c33';
const breadId = 'bc13730f-905f-4547-bf5d-13eceab660fe';

class FakeLive implements LiveConnection {
  final controller = StreamController<Object?>();
  @override
  int? closeCode;

  @override
  Stream<Object?> get messages => controller.stream;

  void send(Object? message) {
    if (!controller.isClosed) controller.add(message);
  }

  void serverClose(int code) {
    closeCode = code;
    controller.close();
  }

  @override
  Future<void> close() async {
    if (!controller.isClosed) await controller.close();
  }
}

/// A household server in memory, following the contract's edit rules.
class FakeServer {
  int revision = 0;
  final items = <String, EntityFields>{};
  final deleted = <String>{};
  final lives = <FakeLive>[];
  int maxEntities = 5000;
  final received = <QueuedEdit>[];

  SyncSnapshot snapshot() =>
      SyncSnapshot(revision: revision, cards: const {}, items: Map.of(items));

  EditResults apply(List<QueuedEdit> edits) {
    received.addAll(edits);
    final results = <EditResult>[];
    final changed = <String>{};
    for (final edit in edits) {
      final id = edit.entityId;
      EditStatus status;
      String? code;
      if (deleted.contains(id)) {
        status = EditStatus.ignored;
      } else if (edit.fields == null) {
        items.remove(id);
        deleted.add(id);
        changed.add(id);
        status = EditStatus.applied;
      } else if (items.containsKey(id)) {
        items[id]!.addAll(edit.fields!);
        changed.add(id);
        status = EditStatus.applied;
      } else if (items.length >= maxEntities) {
        status = EditStatus.rejected;
        code = 'storage_limit_reached';
      } else {
        items[id] = Map.of(edit.fields!);
        changed.add(id);
        status = EditStatus.applied;
      }
      results.add(
        EditResult(editId: edit.editId, status: status, errorCode: code),
      );
    }
    if (changed.isNotEmpty) {
      revision++;
      broadcast(changed);
    }
    return EditResults(results: results, revision: revision);
  }

  /// Another device changes data.
  void otherDevice(String id, EntityFields? fields) {
    if (fields == null) {
      items.remove(id);
      deleted.add(id);
    } else {
      items[id] = fields;
    }
    revision++;
    broadcast({id});
  }

  void broadcast(Set<String> ids) {
    final event = {
      'type': 'changed',
      'revision': revision,
      'changes': [
        for (final id in ids)
          items.containsKey(id)
              ? {
                'entity': 'item',
                'op': 'upsert',
                'data': {'id': id, ...items[id]!},
              }
              : {'entity': 'item', 'op': 'delete', 'id': id},
      ],
    };
    for (final live in lives) {
      live.send(event);
    }
  }
}

EntityFields milk([String name = 'Milk']) => {
  'name': name,
  'completedAt': null,
};

Future<void> until(
  FutureOr<bool> Function() condition, {
  String? reason,
}) async {
  for (var i = 0; i < 500; i++) {
    if (await condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail('Timed out waiting${reason == null ? '' : ' for $reason'}');
}

void main() {
  late Database db;
  late SyncStore store;
  late ShoppingItemRepository items;
  late FakeServer server;
  late FakeSyncApi api;
  late SyncAccountViewModel account;
  late List<Duration> waits;
  late int dataChanges;
  SyncEngine? engine;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    resetStorage();
    db = await DatabaseService.open(inMemoryDatabasePath);
    store = SyncStore(db);
    items = ShoppingItemRepository(db: db, sync: store);
    server = FakeServer();
    api =
        FakeSyncApi()
          ..onGetState = (() async => server.snapshot())
          ..onPostEdits = ((edits) async => server.apply(edits));
    account = SyncAccountViewModel(
      store: SyncSessionStore(),
      api: (_) => api,
      onUnlinked: store.clear,
    );
    await account.load();
    waits = [];
    dataChanges = 0;
  });

  tearDown(() async {
    engine?.dispose();
    engine = null;
    await db.close();
  });

  Future<FakeLive> Function(Uri, String) connector() => (_, _) async {
    final live = FakeLive();
    server.lives.add(live);
    live.send({'type': 'ready', 'revision': server.revision});
    return live;
  };

  SyncEngine startEngine() {
    final created = SyncEngine(
      account: account,
      store: store,
      onDataChanged: () => dataChanges++,
      connect: connector(),
      uploadDelay: Duration.zero,
      wait: (delay) async {
        waits.add(delay);
        await Future<void>.delayed(const Duration(milliseconds: 5));
      },
      followLifecycle: false,
    );
    engine = created;
    return created;
  }

  Future<void> join({bool createdHousehold = false}) => account.signedIn(
    serverUrl: serverUrl,
    grant: grant,
    deviceName: 'Phone',
    createdHousehold: createdHousehold,
  );

  Future<List<String>> names() async =>
      (await items.getAll()).map((item) => item.name).toList()..sort();

  group('backup import', () {
    test(
      'import waits for an in-flight upload and never sends a deletion',
      () async {
        final sync = startEngine();
        await join();
        await until(() => sync.status == SyncStatus.upToDate);
        final uploading = Completer<void>();
        final release = Completer<void>();
        api.onPostEdits = (edits) async {
          uploading.complete();
          await release.future;
          return server.apply(edits);
        };
        await items.create(ShoppingItem(id: breadId, name: 'Bread'));
        await uploading.future;
        var previewed = false;
        final restore = sync.importBackup((_, _) async {
          previewed = true;
          return const BackupData(shoppingItems: []);
        });
        await Future<void>.delayed(Duration.zero);
        expect(previewed, isFalse);
        release.complete();
        expect(await restore, isTrue);
        await until(
          () async => await store.installedRevision() == server.revision,
        );
        expect(await names(), isEmpty);
        expect(server.items.keys, [breadId]);
        expect(server.received.single.fields, isNotNull);
        expect(await store.pendingEdits(), isEmpty);
      },
    );

    test('an import before first sync still needs a decision', () async {
      await join();
      api.fail = const SyncApiException(SyncApiException.unreachable);
      final sync = startEngine();
      await until(() => waits.isNotEmpty);
      await sync.importBackup(
        (_, _) async => BackupData(
          shoppingItems: [ShoppingItem(id: breadId, name: 'Bread')],
        ),
      );
      api.fail = null;
      await until(() => sync.status == SyncStatus.needsChoice);
      expect(server.received, isEmpty);
      expect(await store.installedRevision(), isNull);
      expect(await names(), ['Bread']);
    });

    test('cancel preserves refused work and current data', () async {
      await join();
      await store.installSnapshot(server.snapshot());
      await items.create(ShoppingItem(id: breadId, name: 'Bread'));
      final edit = (await store.pendingEdits()).single;
      await store.refuse([edit.editId], 'storage_limit_reached');
      final sync = startEngine();
      await until(() => sync.status == SyncStatus.refused);
      final imported = await sync.importBackup((linked, unsent) async {
        expect(linked, isTrue);
        expect(unsent, {SyncEntity.item});
        return null;
      });
      expect(imported, isFalse);
      expect(await names(), ['Bread']);
      expect(await store.pendingImports(), isEmpty);
      expect((await store.refusedWork()).single.id, breadId);
    });

    test(
      'live changes and local edits stay separate until explicit merge',
      () async {
        server.items[milkId] = milk();
        final sync = startEngine();
        await join();
        await until(() => sync.status == SyncStatus.upToDate);
        await sync.importBackup(
          (_, _) async => BackupData(
            shoppingItems: [ShoppingItem(id: milkId, name: 'Bread')],
          ),
        );
        expect(sync.status, SyncStatus.needsChoice);
        server.otherDevice(milkId, milk('Changed'));
        await until(
          () async => await store.installedRevision() == server.revision,
        );
        expect(await names(), ['Bread']);
        await items.create(ShoppingItem(id: breadId, name: 'Cheese'));
        expect(await store.pendingEdits(), isEmpty);
        expect(server.received, isEmpty);
        final household = await sync.householdData();
        final local = await store.localEntities(SyncEntity.item);
        await sync.completeFirstSync(household, {
          SyncEntity.item: planItems(
            local,
            household.items,
            FirstSyncChoice.merge,
          ),
        }, expectedLocal: await store.reviewData());
        expect(await names(), ['Bread', 'Changed', 'Cheese']);
        expect(server.received, hasLength(2));
        expect(
          server.received.every(
            (e) => e.fields != null && e.entityId != milkId,
          ),
          isTrue,
        );
        expect(server.deleted, isEmpty);
        expect(await store.pendingImports(), isEmpty);
      },
    );

    test(
      'offline restore survives reconnect even to an empty household',
      () async {
        await join();
        await store.installSnapshot(server.snapshot());
        await items.create(ShoppingItem(id: milkId, name: 'Milk'));
        api.fail = const SyncApiException(SyncApiException.unreachable);
        final sync = startEngine();
        await until(() => waits.isNotEmpty);
        await sync.importBackup((linked, unsent) async {
          expect(linked, isTrue);
          expect(unsent, {SyncEntity.item});
          return BackupData(
            shoppingItems: [ShoppingItem(id: breadId, name: 'Bread')],
          );
        });
        expect(await store.pendingEdits(), isEmpty);
        api.fail = null;
        await until(() => sync.status == SyncStatus.needsChoice);
        expect(await names(), ['Bread']);
        expect(server.received, isEmpty);
        final stale = await sync.householdData();
        server.otherDevice(milkId, milk());
        await expectLater(
          sync.completeFirstSync(stale, {
            SyncEntity.item: const FirstSyncPlan(),
          }, expectedLocal: await store.reviewData()),
          throwsA(isA<FirstSyncReviewChanged>()),
        );
        expect(await names(), ['Bread']);
        expect(await store.pendingImports(), {SyncEntity.item});
        expect(server.received, isEmpty);
      },
    );

    test(
      'an interrupted merge resumes without duplicating its upload',
      () async {
        final sync = startEngine();
        await join();
        await until(() => sync.status == SyncStatus.upToDate);
        await sync.importBackup(
          (_, _) async => BackupData(
            shoppingItems: [ShoppingItem(id: breadId, name: 'Bread')],
          ),
        );
        String? attemptedId;
        api.onPostEdits = (edits) async {
          if (attemptedId == null) {
            attemptedId = edits.single.editId;
            throw const SyncApiException(SyncApiException.unreachable);
          }
          return server.apply(edits);
        };
        await sync.completeFirstSync(server.snapshot(), {
          SyncEntity.item: FirstSyncPlan.uploadAll([breadId]),
        }, expectedLocal: await store.reviewData());
        await until(() => sync.status == SyncStatus.upToDate);
        expect(server.received.single.editId, attemptedId);
        expect(server.items, hasLength(1));
        expect(await names(), ['Bread']);
      },
    );
  });

  test('an empty device takes the household data', () async {
    server.items[milkId] = milk();
    server.revision = 3;
    final sync = startEngine();
    await join();

    await until(() => sync.status == SyncStatus.upToDate);
    expect(await names(), ['Milk']);
    expect(await store.installedRevision(), 3);
    expect(server.received, isEmpty);
    expect(dataChanges, greaterThan(0));
  });

  test('a new household takes local data under fresh IDs', () async {
    await items.create(ShoppingItem(id: breadId, name: 'Bread'));
    final sync = startEngine();
    await join(createdHousehold: true);

    await until(() => sync.status == SyncStatus.upToDate);
    expect(server.items.values.single['name'], 'Bread');
    final uploadedId = server.items.keys.single;
    expect(uploadedId, isNot(breadId));
    expect((await items.getAll()).single.id, uploadedId);
    await until(() => server.revision == 1);
    expect(await store.pendingEdits(), isEmpty);
  });

  group('existing or uncertain household', () {
    setUp(() async {
      await items.create(ShoppingItem(id: breadId, name: 'Bread'));
    });

    Future<void> expectReview(SyncEngine sync) async {
      await until(() => sync.status == SyncStatus.needsChoice);
      expect(sync.needsChoice, {SyncEntity.item});
      expect(await names(), ['Bread']);
      expect(server.received, isEmpty);
      expect(await store.pendingEdits(), isEmpty);
      expect(await store.installedRevision(), isNull);
    }

    test(
      'revision zero alone does not authorize an upload, even after reconnect',
      () async {
        final sync = startEngine();
        await join();
        await expectReview(sync);
        server.lives.single.serverClose(1006);
        await until(() => server.lives.length == 2);
        await expectReview(sync);
      },
    );

    test(
      'rejoining after deletion cannot silently restore old entries',
      () async {
        server.deleted.add(breadId);
        server.revision = 8;
        final sync = startEngine();
        await join();
        await expectReview(sync);
        final local = await store.reviewData();
        await sync.completeFirstSync(server.snapshot(), {
          SyncEntity.item: planItems(
            local[SyncEntity.item]!,
            server.items,
            FirstSyncChoice.household,
          ),
        }, expectedLocal: local);
        expect(await names(), isEmpty);
        expect(server.received, isEmpty);
        expect(await store.installedRevision(), 8);
      },
    );

    test(
      'explicit merge can bring back a deleted item under a fresh ID',
      () async {
        server.deleted.add(breadId);
        server.revision = 8;
        final sync = startEngine();
        await join();
        await expectReview(sync);
        final local = await store.reviewData();
        await sync.completeFirstSync(server.snapshot(), {
          SyncEntity.item: planItems(
            local[SyncEntity.item]!,
            server.items,
            FirstSyncChoice.merge,
          ),
        }, expectedLocal: local);
        expect(server.received.single.entityId, isNot(breadId));
        expect(server.items.values.single['name'], 'Bread');
      },
    );

    test(
      'reloading a saved registration loses automatic upload permission',
      () async {
        await join(createdHousehold: true);
        await account.load();
        await expectReview(startEngine());
      },
    );

    test('a failed first download cannot auto-upload on retry', () async {
      var first = true;
      api.onGetState = () async {
        if (first) {
          first = false;
          throw const SyncApiException(SyncApiException.unreachable);
        }
        return server.snapshot();
      };
      final sync = startEngine();
      await join(createdHousehold: true);
      await expectReview(sync);
      expect(waits, isNotEmpty);
    });

    test(
      'registration cannot seed a collection already cleared on another device',
      () async {
        server.revision = 2;
        final sync = startEngine();
        await join(createdHousehold: true);
        await expectReview(sync);
      },
    );

    test(
      'a concurrent change stops automatic upload before the local commit',
      () async {
        var reads = 0;
        api.onGetState = () async {
          if (++reads == 2) server.otherDevice(milkId, milk());
          return server.snapshot();
        };
        final sync = startEngine();
        await join(createdHousehold: true);
        await expectReview(sync);
        expect(server.items.keys, [milkId]);
      },
    );

    test('a reused revision cannot hide a changed household', () async {
      final sync = startEngine();
      await join();
      await expectReview(sync);
      final reviewed = await sync.householdData();
      final local = await store.reviewData();
      server.items[milkId] = milk();
      await expectLater(
        sync.completeFirstSync(reviewed, {
          SyncEntity.item: const FirstSyncPlan(),
        }, expectedLocal: local),
        throwsA(isA<FirstSyncReviewChanged>()),
      );
      await expectReview(sync);
    });

    test(
      'a missing decision cannot implicitly clear a local collection',
      () async {
        final sync = startEngine();
        await join();
        await expectReview(sync);
        await expectLater(
          sync.completeFirstSync(
            server.snapshot(),
            {},
            expectedLocal: await store.reviewData(),
          ),
          throwsA(isA<FirstSyncReviewChanged>()),
        );
        await expectReview(sync);
      },
    );

    test('a household change invalidates a removal decision', () async {
      final sync = startEngine();
      await join();
      await expectReview(sync);
      final reviewed = await sync.householdData();
      final local = await store.reviewData();
      server.otherDevice(milkId, milk());
      await expectLater(
        sync.completeFirstSync(reviewed, {
          SyncEntity.item: const FirstSyncPlan(),
        }, expectedLocal: local),
        throwsA(isA<FirstSyncReviewChanged>()),
      );
      await expectReview(sync);
    });

    test(
      'a local change during review cannot be discarded by a stale plan',
      () async {
        final sync = startEngine();
        await join();
        await expectReview(sync);
        final reviewed = await store.reviewData();
        await items.update(ShoppingItem(id: breadId, name: 'Rye bread'));
        await expectLater(
          sync.completeFirstSync(server.snapshot(), {
            SyncEntity.item: const FirstSyncPlan(),
          }, expectedLocal: reviewed),
          throwsA(isA<FirstSyncReviewChanged>()),
        );
        expect(await names(), ['Rye bread']);
        expect(await store.installedRevision(), isNull);
        expect(server.received, isEmpty);
      },
    );
  });

  test('data on both sides waits for the user', () async {
    server.items[milkId] = milk();
    await items.create(ShoppingItem(id: breadId, name: 'Bread'));
    final sync = startEngine();
    await join();

    await until(() => sync.status == SyncStatus.needsChoice);
    expect(sync.needsChoice, {SyncEntity.item});
    expect(await names(), ['Bread']);
    expect(server.received, isEmpty);
    expect(await store.installedRevision(), isNull);
  });

  test('a merge chosen by the user is saved, uploaded and synced', () async {
    server.items[milkId] = milk();
    server.revision = 2;
    await items.create(ShoppingItem(id: 'local-milk', name: 'milk'));
    await items.create(ShoppingItem(id: breadId, name: 'Bread'));
    final sync = startEngine();
    await join();
    await until(() => sync.status == SyncStatus.needsChoice);

    final household = await sync.householdData();
    final local = await store.localEntities(SyncEntity.item);
    await sync.completeFirstSync(household, {
      SyncEntity.item: planItems(local, household.items, FirstSyncChoice.merge),
    }, expectedLocal: await store.reviewData());

    await until(() => sync.status == SyncStatus.upToDate);
    expect(sync.needsChoice, isEmpty);
    expect(server.items.values.map((f) => f['name']).toSet(), {
      'Milk',
      'Bread',
    });
    expect(server.items.containsKey(breadId), isFalse);
    final rows = await items.getAll();
    expect(rows.map((i) => i.id).toSet(), server.items.keys.toSet());
    expect(await store.pendingEdits(), isEmpty);
  });

  test('follows live changes and uploads local ones', () async {
    server.items[milkId] = milk();
    final sync = startEngine();
    await join();
    await until(() => sync.status == SyncStatus.upToDate);

    server.otherDevice(breadId, milk('Bread'));
    await until(() async => (await names()).length == 2, reason: 'live event');
    expect(await names(), ['Bread', 'Milk']);

    await items.update(ShoppingItem(id: milkId, name: 'Oat milk'));
    await until(() => server.items[milkId]?['name'] == 'Oat milk');
    expect(server.received.last.fields, {'name': 'Oat milk'});
  });

  test('a missed revision fetches a fresh snapshot', () async {
    final sync = startEngine();
    await join();
    await until(() => sync.status == SyncStatus.upToDate);
    final downloads = api.calls.where((c) => c.startsWith('getState')).length;

    // Revision 2 arrives without revision 1.
    server.items[milkId] = milk();
    server.revision = 2;
    server.broadcast({milkId});

    await until(
      () => api.calls.where((c) => c.startsWith('getState')).length > downloads,
    );
    await until(() async => await store.installedRevision() == 2);
    expect(await names(), ['Milk']);
  });

  test('refused changes stay local and can be retried', () async {
    server.maxEntities = 0;
    final sync = startEngine();
    await join();
    await until(() => sync.status == SyncStatus.upToDate);

    await items.create(ShoppingItem(id: breadId, name: 'Bread'));
    await until(() => sync.refused.isNotEmpty);
    expect(sync.refused.single.code, 'storage_limit_reached');
    expect(await names(), ['Bread']);

    server.maxEntities = 10;
    expect(sync.status, SyncStatus.refused);
    await sync.resolveRefused(sync.refused.single, retry: true);
    await until(() => server.items.containsKey(breadId));
    await until(() => sync.refused.isEmpty);
  });

  test(
    'offline startup shows refused work and queues a retry until reconnect',
    () async {
      await join();
      await store.installSnapshot(server.snapshot());
      await items.create(ShoppingItem(id: breadId, name: 'Bread'));
      await store.refuse([
        (await store.pendingEdits()).single.editId,
      ], 'storage_limit_reached');
      api.fail = const SyncApiException(SyncApiException.unreachable);
      final sync = startEngine();
      await until(
        () => sync.status == SyncStatus.offline && sync.refused.isNotEmpty,
      );
      expect(sync.refused.single.name, 'Bread');
      expect(
        await sync.resolveRefused(sync.refused.single, retry: true),
        isTrue,
      );
      expect(sync.status, isNot(SyncStatus.upToDate));
      expect((await store.pendingEdits()).single.entityId, breadId);
      expect(server.received, isEmpty);
      api.fail = null;
      await until(() => sync.status == SyncStatus.upToDate);
      expect(server.items[breadId], milk('Bread'));
      expect(await store.hasOutstandingEdits(), isFalse);
    },
  );

  test(
    'unrelated uploads continue and stale restore cannot discard work',
    () async {
      server.items[milkId] = milk();
      await join();
      await store.installSnapshot(server.snapshot());
      await items.update(ShoppingItem(id: milkId, name: 'Oat milk'));
      await store.refuse([
        (await store.pendingEdits()).single.editId,
      ], 'invalid_request');
      final sync = startEngine();
      await until(() => sync.status == SyncStatus.refused);
      final original = sync.refused.single;
      await items.create(ShoppingItem(id: breadId, name: 'Bread'));
      await until(() => server.items.containsKey(breadId));
      server.otherDevice(milkId, milk('Changed'));
      await until(() => sync.refused.single.household?['name'] == 'Changed');
      expect(sync.status, SyncStatus.refused);
      expect(await sync.resolveRefused(original, retry: false), isFalse);
      expect(await names(), ['Bread', 'Oat milk']);
      expect(
        await sync.resolveRefused(sync.refused.single, retry: false),
        isTrue,
      );
      expect(await names(), ['Bread', 'Changed']);
      expect(sync.status, SyncStatus.upToDate);
    },
  );

  test('a refusal stops dependent edits already waiting for upload', () async {
    await join();
    await store.installSnapshot(server.snapshot());
    server.maxEntities = 0;
    await items.create(ShoppingItem(id: breadId, name: 'Bread'));
    await items.update(ShoppingItem(id: breadId, name: 'Rye bread'));
    final sync = startEngine();
    await until(() => sync.status == SyncStatus.refused);
    expect(server.received.single.fields, milk('Bread'));
    expect(sync.refused.single.name, 'Rye bread');
    server.maxEntities = 1;
    await sync.resolveRefused(sync.refused.single, retry: true);
    await until(() => sync.status == SyncStatus.upToDate);
    expect(server.items[breadId], milk('Rye bread'));
  });

  test(
    'edits made during catch-up upload alongside an existing refusal',
    () async {
      await join();
      await store.installSnapshot(server.snapshot());
      await items.create(ShoppingItem(id: breadId, name: 'Bread'));
      await store.refuse([
        (await store.pendingEdits()).single.editId,
      ], 'storage_limit_reached');
      final download = Completer<SyncSnapshot>();
      api.onGetState = () => download.future;
      final sync = startEngine();
      await until(() => api.calls.any((call) => call.startsWith('getState')));
      await items.create(ShoppingItem(id: milkId, name: 'Milk'));
      download.complete(server.snapshot());
      await until(() => server.items.containsKey(milkId));
      expect(sync.status, SyncStatus.refused);
      expect(server.received.single.entityId, milkId);
    },
  );

  test('a revoked session unlinks and keeps local data', () async {
    server.items[milkId] = milk();
    final sync = startEngine();
    await join();
    await until(() => sync.status == SyncStatus.upToDate);

    server.lives.last.serverClose(LiveCloseCode.unauthenticated);

    await until(() => account.session == null);
    expect(account.sessionEnd, SyncSessionEnd.revoked);
    expect(sync.status, SyncStatus.off);
    expect(await store.installedRevision(), isNull);
    expect(await names(), ['Milk']);
  });

  test('reconnects after losing the connection', () async {
    final sync = startEngine();
    await join();
    await until(() => sync.status == SyncStatus.upToDate);
    final connections = server.lives.length;

    // Changes made while the connection is down arrive with the snapshot.
    server.lives.last.serverClose(1006);
    server.items[milkId] = milk();
    server.revision = 5;

    await until(() => server.lives.length > connections);
    await until(() async => (await names()).isNotEmpty);
    expect(waits, isNotEmpty);
    expect(await names(), ['Milk']);
  });

  test('waits as long as the server asks when rate limited', () async {
    var first = true;
    api.onGetState = () async {
      if (first) {
        first = false;
        throw const SyncApiException(
          'rate_limited',
          statusCode: 429,
          retryAfter: 30,
        );
      }
      return server.snapshot();
    };
    final sync = startEngine();
    await join();

    await until(() => sync.status == SyncStatus.upToDate);
    expect(waits.first, const Duration(seconds: 30));
  });

  test('does not sync with an incompatible server', () async {
    api.serverInfo = info(protocolVersion: 2);
    final sync = startEngine();
    await join();

    await until(() => sync.status == SyncStatus.incompatible);
    expect(server.lives, isEmpty);
  });
}
