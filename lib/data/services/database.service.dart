import 'package:sqflite/sqflite.dart';

const _loyaltyCardsTable = 'loyalty_cards';
const _shoppingItemsTable = 'shopping_items';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();

  factory DatabaseService() => _instance;

  DatabaseService._internal();

  static const version = 4;

  Database? _db;

  Future<void> init() async {
    if (_db != null) return;

    _db = await open('myapp.db');
  }

  /// Opens the app database at [path], creating or upgrading it.
  static Future<Database> open(String path) {
    return openDatabase(
      path,
      version: version,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Database get database {
    if (_db == null) {
      throw Exception('Database is not initialized!');
    }
    return _db!;
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute(
      'CREATE TABLE $_loyaltyCardsTable (id TEXT PRIMARY KEY, name TEXT, barcode TEXT, barcode_format INTEGER, color NUMBER, usage_count INTEGER, updated_at INTEGER)',
    );
    await db.execute(
      'CREATE TABLE $_shoppingItemsTable (id TEXT PRIMARY KEY, name TEXT, updated_at INTEGER, completed_at INTEGER)',
    );
    await _createSyncTables(db);
    await _createImportTable(db);
  }

  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE $_loyaltyCardsTable ADD COLUMN barcode_format INTEGER',
      );
    }
    if (oldVersion < 3) {
      await _createSyncTables(db);
    }
    if (oldVersion < 4) {
      await _createImportTable(db);
    }
  }

  static Future<void> _createImportTable(Database db) =>
      db.execute('CREATE TABLE sync_import (entity TEXT PRIMARY KEY)');

  /// Sync bookkeeping, empty until a household is linked. See SyncStore.
  static Future<void> _createSyncTables(Database db) async {
    // One row once household data is installed: its revision.
    await db.execute(
      'CREATE TABLE sync_state (id INTEGER PRIMARY KEY CHECK (id = 1), revision INTEGER NOT NULL)',
    );
    // The installed server data, as JSON fields per entity.
    await db.execute(
      'CREATE TABLE sync_base (entity TEXT NOT NULL, id TEXT NOT NULL, fields TEXT NOT NULL, PRIMARY KEY (entity, id))',
    );
    // Local edits in the order they were made.
    await db.execute(
      'CREATE TABLE sync_edits (seq INTEGER PRIMARY KEY AUTOINCREMENT, edit_id TEXT NOT NULL UNIQUE, entity TEXT NOT NULL, entity_id TEXT NOT NULL, fields TEXT, status TEXT NOT NULL, ack_revision INTEGER, error_code TEXT)',
    );
    await db.execute(
      'CREATE INDEX sync_edits_entity ON sync_edits (entity, entity_id)',
    );
  }
}
