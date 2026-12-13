import 'dart:async';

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

  Future<void> join() =>
      account.signedIn(serverUrl: serverUrl, grant: grant, deviceName: 'Phone');

  Future<List<String>> names() async =>
      (await items.getAll()).map((item) => item.name).toList()..sort();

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
    await join();

    await until(() => sync.status == SyncStatus.upToDate);
    expect(server.items.values.single['name'], 'Bread');
    final uploadedId = server.items.keys.single;
    expect(uploadedId, isNot(breadId));
    expect((await items.getAll()).single.id, uploadedId);
    await until(() => server.revision == 1);
    expect(await store.pendingEdits(), isEmpty);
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
    });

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
    expect(sync.refused.single.$3, 'storage_limit_reached');
    expect(await names(), ['Bread']);

    server.maxEntities = 10;
    await sync.retryRefused(SyncEntity.item, breadId);
    await until(() => server.items.containsKey(breadId));
    await until(() => sync.refused.isEmpty);
  });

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
