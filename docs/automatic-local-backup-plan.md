# Automatic Local Backup Plan

**Deferred proposal.** Before implementation, define how long to keep older
copies and how to recover after a synchronized deletion. Overwriting the only
backup could destroy the last recoverable copy. The single-file approach below
is provisional. Restore must follow the [import requirements](requirements.md#manual-backup-and-restore).

## Goal

Offer an optional automatic backup that writes Cardea's existing JSON backup to
a local folder chosen by the user. The SQLite database remains the application's
source of truth; the JSON file is only for user-controlled recovery after a
reinstall, device loss, or manual restore.

## Privacy and product boundaries

- Keep backup independent of household sync. Never upload the backup file to
  a Cardea server.
- Do not integrate directly with named cloud providers or require provider
  accounts in Cardea.
- Do not create an external backup without the user's explicit opt-in and
  folder selection.
- Keep manual **Create backup** and **Restore backup** available whether or not
  automatic backup is enabled.
- Describe the feature as an automatic *local backup*. Do not imply that a
  provider has synced, retained, or successfully restored the file.

## Implementation steps

1. Define the user-facing contract.
   - Add an **Automatic local backup** setting, disabled by default.
   - Explain that the user chooses a folder and Cardea writes a readable JSON
     recovery file there.
   - Show the latest successful backup time and a clear disabled/error state.

2. Store only local backup configuration.
   - Persist the enabled state, selected-folder access reference, last success
     time, and a dirty flag in local preferences.
   - Do not store provider credentials, account data, or a provider-specific
     configuration.
   - Treat revoked or stale folder access as an error that disables automatic
     writes until the user chooses a folder again.

3. Reuse the existing backup format.
   - Generate automatic backups with `BackupData`, including both loyalty cards
     and shopping items.
   - Keep format-version validation and transactional restore behavior shared
     with manual import/export.
   - Use a stable filename such as `cardea-backup.json` so each successful
     automatic backup replaces the prior one.

4. Add a small platform storage boundary.
   - First assess whether the existing file-picker package can select a folder
     and retain write access on both platforms. Do not change `pubspec.yaml`
     without explicit approval.
   - On Android, use a user-selected Storage Access Framework document tree and
     retain its URI permission.
   - On iOS, use a user-selected Files directory and retain a security-scoped
     bookmark.
   - Keep this behind one Dart-facing interface so the rest of the app remains
     provider-agnostic.

5. Write snapshots defensively.
   - Create one app-lifetime `AutomaticBackupService`, constructed at app
     startup and passed to the mutation and import flows. Avoid a static global
     so the service can be tested and replaced.
   - Let successful mutations call `requestBackup()` without awaiting it; the
     database mutation remains the only operation that blocks the UI flow.
   - Serialize the current data from committed SQLite state, not widget state.
   - Write a temporary file and replace the previous backup only after the new
     file is complete, where the selected storage supports that operation.
   - Preserve the last known-good backup when a write fails, and surface a
     non-sensitive error in Settings.

6. Decide when to write.
   - Have the backup service debounce rapid requests for a short interval
     (initially about one second) and allow only one write at a time.
   - If a change arrives while a write is in progress, mark the backup pending;
     after the write completes, create one fresh snapshot rather than running
     overlapping writes that could restore stale data.
   - Request one backup after a successful import transaction, not one per
     imported record.
   - Mark the backup dirty after a successful card or shopping-list mutation.
   - At the root app lifecycle level, attempt a backup when the app backgrounds
     only if automatic backup is enabled and data is dirty.
   - Treat lifecycle writes as best effort: a process may be killed without a
     lifecycle callback.
   - Add a foreground freshness policy so backups do not depend solely on an
     app-close event; start with at most one automatic write per day.
   - Keep a visible **Back up now** action for an immediate user-requested
     snapshot.

7. Cover failure and recovery paths.
   - Handle cancelled folder selection, unavailable storage, revoked access,
     full storage, malformed backup data, and interrupted writes.
   - Ensure automatic backup failures never block normal card or shopping-list
     changes.
   - Preserve the existing explicit confirmation before restore replaces data.

8. Validate on real devices.
   - Verify folder selection, write, replacement, and restore on Android local
     storage and at least one installed document provider.
   - Verify the equivalent Files/iCloud Drive flow on iOS, including access
     after app relaunch and a revoked-permission failure.
   - Verify that uninstall/reinstall recovery works from the chosen external
     folder, while no automatic external file is created before opt-in.

## Deferred

- Guaranteed clock-based background backups.
- Direct Google Drive, iCloud, or other provider APIs.
- Provider status, sync, retention, or restore-success reporting.
- Backup-file encryption. Revisit this separately because it requires an
  explicit password/key-recovery design and dependency/security review.
