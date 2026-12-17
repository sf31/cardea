# Database schema

Cardea stores local data in `myapp.db` (SQLite schema **v4**).
[DatabaseService](../lib/data/services/database.service.dart) defines the
tables, indexes and upgrade steps. App and database versions are independent.

## Schema versions

| Schema | Change                                                                         |
|--------|--------------------------------------------------------------------------------|
| v1     | Created `loyalty_cards` and `shopping_items`.                                  |
| v2     | Added nullable `barcode_format`. Cardea 1.3.1 used this schema.                |
| v3     | Added `sync_state`, `sync_base` and `sync_edits` without changing local data.  |
| v4     | Added `sync_import` for linked backup restores. Cardea 1.4.0 uses this schema. |

## Schema change checklist

- [ ] Increment `DatabaseService.version` and update fresh database creation.
- [ ] Add an upgrade step for existing installations. Preserve user data
  and keep upgrades from every supported version working.
- [ ] Test fresh installs and upgrades with populated databases, including
  linked devices with pending changes.
- [ ] Check compatibility with older JSON backups and update this guide.

## Local tables

Both tables use a text primary key (`id`), a display name (`name`) and a
local timestamp (`updated_at`). Timestamps use milliseconds since the Unix
epoch. The models default a missing update time to the current time.

| Table                                                         | Column           | Storage and meaning                                                          |
|---------------------------------------------------------------|------------------|------------------------------------------------------------------------------|
| [loyalty_cards](../lib/data/models/loyalty_card.model.dart)   | `barcode`        | Text preserves leading zeros.                                                |
|                                                               | `barcode_format` | Scanner format number. Missing or unrecognized values fall back to Code 128. |
|                                                               | `color`          | ARGB integer.                                                                |
|                                                               | `usage_count`    | Local counter. Missing values default to zero.                               |
| [shopping_items](../lib/data/models/shopping_item.model.dart) | `completed_at`   | Completion timestamp. `NULL` means the item is active.                       |

## Sync tables

[SyncStore](../lib/data/sync/sync_store.dart) tracks each collection by
entity type (`card` or `item`). The displayed collection is the household
copy with local edits applied in order, except during import review.

| Table         | Purpose                                                                                                                                                        |
|---------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `sync_state`  | One installed household revision. Without it, sync is off or first sync is pending and local changes are not queued.                                           |
| `sync_base`   | Household fields as JSON, keyed by entity type and ID. Barcode formats use protocol identifiers such as `ean13`.                                               |
| `sync_edits`  | Ordered edits with a unique edit ID. Fields are JSON or `NULL` for deletion. Status is `pending`, `acked` with `ack_revision`, or `refused` with `error_code`. |
| `sync_import` | One marker per restored collection awaiting review. Its displayed rows and later changes stay local.                                                           |

Leaving a household clears the sync tables and keeps the displayed data.

## Repository writes

[GenericRepository](../lib/data/repositories/generic.repository.dart)
timestamps creates and updates. Creating an existing ID replaces its row.
`setAll` replaces a table and compares the old and new rows.

For a synced collection, the write and its queued edit share a transaction.
Creations send all shared fields, updates send only changed shared fields,
and deletions send the ID. Changes to `usage_count` or `updated_at` alone
never queue an edit.

[Backup import](household-sync.md#backup-import) bypasses `setAll`.
In one transaction, `SyncStore.restoreBackup` replaces selected local rows,
clears their queued work and marks linked collections for review. Household
updates still refresh `sync_base`. Confirming the merge saves the plan and
removes the markers atomically.
