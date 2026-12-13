import 'package:sqflite/sqflite.dart';

import '../models/base.model.dart';
import '../sync/sync_models.dart';
import '../sync/sync_store.dart';

abstract class GenericRepository<T extends BaseModel> {
  final Database db;
  final String tableName;

  /// Queues each change for the household while sync is active.
  final SyncStore? sync;

  GenericRepository(this.db, this.tableName, {this.sync});

  T fromMap(Map<String, dynamic> map);

  Map<String, Object?> toMap(T entity);

  SyncEntity get syncEntity;

  /// The fields of [entity] shared with the household.
  EntityFields syncFields(T entity);

  Future<List<T>> getAll() async {
    final List<Map<String, dynamic>> maps = await db.query(tableName);
    return List.generate(maps.length, (i) {
      return fromMap(maps[i]);
    });
  }

  /// Replaces every entity. Runs in [executor] when given, which must then
  /// be a transaction, so the change and its queued edits stay together.
  Future<void> setAll(List<T> entities, {DatabaseExecutor? executor}) async {
    if (executor == null) {
      return db.transaction((txn) => setAll(entities, executor: txn));
    }
    final before = {
      for (final entity in await _readAll(executor)) entity.id: entity,
    };
    await executor.delete(tableName);
    final after = <String, T>{};
    for (var entity in entities) {
      await executor.insert(
        tableName,
        toMap(_getEntityWithUpdatedAt(entity)),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      after[entity.id] = entity;
    }
    for (final id in {...before.keys, ...after.keys}) {
      await _queue(executor, id, before[id], after[id]);
    }
  }

  Future<void> create(T entity) {
    return db.transaction((txn) async {
      final before = await _read(txn, entity.id);
      await txn.insert(
        tableName,
        toMap(_getEntityWithUpdatedAt(entity)),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _queue(txn, entity.id, before, entity);
    });
  }

  Future<void> update(T entity) {
    return db.transaction((txn) async {
      final before = await _read(txn, entity.id);
      await txn.update(
        tableName,
        toMap(_getEntityWithUpdatedAt(entity)),
        where: 'id = ?',
        whereArgs: [entity.id],
      );
      if (before != null) await _queue(txn, entity.id, before, entity);
    });
  }

  Future<void> delete(String id) {
    return db.transaction((txn) async {
      final before = await _read(txn, id);
      await txn.delete(tableName, where: 'id = ?', whereArgs: [id]);
      await _queue(txn, id, before, null);
    });
  }

  Future<List<T>> _readAll(DatabaseExecutor executor) async {
    final rows = await executor.query(tableName);
    return rows.map(fromMap).toList();
  }

  Future<T?> _read(DatabaseExecutor executor, String id) async {
    final rows = await executor.query(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : fromMap(rows.first);
  }

  Future<void> _queue(DatabaseExecutor txn, String id, T? before, T? after) {
    final store = sync;
    if (store == null) return Future.value();
    return store.queueChange(
      txn,
      syncEntity,
      id,
      before == null ? null : syncFields(before),
      after == null ? null : syncFields(after),
    );
  }

  T _getEntityWithUpdatedAt(T entity) {
    final now = DateTime.now();
    return entity.copyWith(updatedAt: now) as T;
  }
}
