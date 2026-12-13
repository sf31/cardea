# Database Schema

This document records the current SQLite implementation. Existing installations
contain user data. Preserve it through every schema upgrade.

## Schema versions

- Database file: `myapp.db`
- Published app (v1.3.1): schema version `2`, local data only.
- Development build: schema version `4`, including linked backup imports.
- Owner: `DatabaseService`
- Source: `lib/data/services/database.service.dart`

## Migration Rules

- Do not edit the version `1` table definitions in a way that assumes existing
  installs will be recreated.
- Any schema change must increment the `openDatabase` version.
- Any schema change must add an `onUpgrade` migration from the previous version.
- Migrations must preserve existing user data.
- Import/export compatibility should be considered when changing persisted
  fields.

### Version 1 to 2

Schema `v2` adds the nullable `barcode_format` column to `loyalty_cards`.
Existing cards remain readable and default to Code 128 when the value is null.

### Version 2 to 3

Schema `v3` adds the empty sync tables below. Existing cards and shopping items
are unchanged. The tables stay empty until first sync is committed.

### Version 3 to 4

Schema `v4` adds an empty `sync_import` table. Existing collections,
household state and queued edits are unchanged.

## Schema Change Checklist

Before releasing a schema change:

- [ ] Increment the `openDatabase` version.
- [ ] Add an `onUpgrade` migration for every previously published version that
  can upgrade to the new version.
- [ ] Keep migration code data-preserving unless a destructive change is
  explicitly intentional.
- [ ] Verify a fresh install creates the expected latest schema.
- [ ] Verify an upgrade from the previous published app preserves existing
  cards and shopping items.
- [ ] Check whether JSON import/export needs compatibility handling.
- [ ] Update this document with the new schema version.

## Table: `loyalty_cards`

Created by schema `v1`; `barcode_format` was added in schema `v2`:

```sql
CREATE TABLE loyalty_cards (
  id TEXT PRIMARY KEY,
  name TEXT,
  barcode TEXT,
  barcode_format INTEGER,
  color NUMBER,
  usage_count INTEGER,
  updated_at INTEGER
)
```

Model mapping: `LoyaltyCard`

| Column | Dart field | Type | Notes |
| --- | --- | --- | --- |
| `id` | `id` | `String` | Primary key. |
| `name` | `name` | `String` | Card display name. |
| `barcode` | `barcode` | `String` | Stored barcode payload. |
| `barcode_format` | `barcodeFormat` | `int` | Scanner `BarcodeFormat.rawValue`; legacy null values default to Code 128. |
| `color` | `color` | `Color` | Stored as ARGB integer via `toARGB32()`. |
| `usage_count` | `usageCount` | `int` | Defaults to `0` when missing in `fromMap`. |
| `updated_at` | `updatedAt` | `DateTime` | Milliseconds since epoch; defaults to now when missing. |

## Table: `shopping_items`

Created by schema `v1`:

```sql
CREATE TABLE shopping_items (
  id TEXT PRIMARY KEY,
  name TEXT,
  updated_at INTEGER,
  completed_at INTEGER
)
```

Model mapping: `ShoppingItem`

| Column | Dart field | Type | Notes |
| --- | --- | --- | --- |
| `id` | `id` | `String` | Primary key. Generated with UUID for new items. |
| `name` | `name` | `String` | Item display name. |
| `updated_at` | `updatedAt` | `DateTime` | Milliseconds since epoch; defaults to now when missing. |
| `completed_at` | `completedAt` | `DateTime?` | `NULL` means item is not completed. |

## Sync tables

Created by schemas `v3` and `v4`. Owner: `SyncStore` in
`lib/data/sync/sync_store.dart`. See sections 9–10 of the cardea-sync contract.

```sql
CREATE TABLE sync_state (id INTEGER PRIMARY KEY CHECK (id = 1), revision INTEGER NOT NULL)
CREATE TABLE sync_base (entity TEXT NOT NULL, id TEXT NOT NULL, fields TEXT NOT NULL, PRIMARY KEY (entity, id))
CREATE TABLE sync_edits (seq INTEGER PRIMARY KEY AUTOINCREMENT, edit_id TEXT NOT NULL UNIQUE, entity TEXT NOT NULL, entity_id TEXT NOT NULL, fields TEXT, status TEXT NOT NULL, ack_revision INTEGER, error_code TEXT)
CREATE INDEX sync_edits_entity ON sync_edits (entity, entity_id)
CREATE TABLE sync_import (entity TEXT PRIMARY KEY)
```

| Table | Purpose |
| --- | --- |
| `sync_state` | One row with the installed household revision. No row means sync is off or first sync is pending. Local changes are not queued yet. |
| `sync_import` | One row per restored collection (`card` or `item`) awaiting review. Its displayed rows stay local, including any subsequent edits. |
| `sync_base` | The installed household data: `entity` is `card` or `item`, `fields` the synced fields as JSON (barcode formats as Cardea identifiers such as `ean13`). |
| `sync_edits` | Local edits in order. `fields` holds the JSON fields to set, `NULL` for a deletion. `status` is `pending`, `acked` (with `ack_revision`) or `refused` (with `error_code`). |

Except during import review, synced collections show `sync_base` with
`sync_edits` applied in order. Card `usage_count` and `updated_at` stay local
and are never synced. Leaving the household empties the sync tables and keeps
the displayed data.

## Repository Behavior

- `GenericRepository.create` uses `ConflictAlgorithm.replace`.
- `GenericRepository.create` and `GenericRepository.update` stamp `updated_at`
  with the current time before writing.
- `GenericRepository.setAll` clears the full table, then inserts each entity.
- While sync is on, `create`, `update`, `delete` and `setAll` queue an edit in
  the same transaction as the change: all fields for a creation, only changed
  synced fields for an update (none for a usage count change), a deletion
  otherwise.
- [Backup import](features/household-sync.md#backup-import) bypasses `setAll`.
  `SyncStore.restoreBackup` replaces selected local rows, clears only their
  queued work and marks those collections for review when linked, all in
  one transaction. Snapshots and live updates still refresh the household
  base. Review commits the merge plan and removes the markers atomically.
