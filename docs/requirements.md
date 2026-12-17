# Cardea product requirements

Cardea is a free, ad-free loyalty card wallet and shopping list. Both
tasks should stay quick and reliable offline on Android and iOS.

See [household sync](household-sync.md) for user workflows and
known limitations. [Ideas](../ideas.md) are outside the current requirements.

## Everyday use

- **Cards.** Scan or type a card number, choose a format and color, edit,
  search by name, and sort alphabetically or by local usage. Preserve the
  exact barcode, including leading zeros. Show a readable, copyable value
  even if the barcode cannot be drawn.
- **Shopping.** Keep one list. Support quick entry, renaming, checking off
  purchases and restoring completed items. Keep completed items until
  the user clears them together. Individual deletion is planned.
- **Preferences.** Support English and Italian, light and dark themes, and
  portrait use. Keep preferences and card usage counts specific to the device.

## Privacy and ownership

- The wallet, list and manual backups work without an account or a server.
  Upgrading an existing installation must never enable sync or upload data
  without the user's consent.
- No tracking, analytics or telemetry. Explain what leaves the device and
  who can read it before the user connects.
- One trusted household shares all cards and one shopping list. Every
  linked device can view, edit and delete shared data. No private subsets,
  per-person roles or primary device.
- Synced data is not end-to-end encrypted. The server operator can read
  the synced cards and shopping list.
- Offer the official Cardea service as the default choice when enabling
  sync. Support self-hosting through a custom server address. The operator
  controls registration according to capacity.

## Preventing accidental loss

Preserve existing data through [database upgrades](database-schema.md).
Explain the scope of a destructive action before confirmation, including
whether other phones are affected. A failed operation must identify any
partial result. Never report a failed save as successful.

Clearing completed items targets only the items shown as completed when
the action began. Exclude items restored before deletion and any newly
completed items. A delayed offline deletion can still win over a remote
edit under the current protocol. See [everyday sync](household-sync.md#everyday-sync).

## Manual backup and restore

Export cards, shopping items including completed ones, or both to a readable
JSON file. Explain that anyone with the file can read it. Exclude account
credentials, sessions and sync metadata. Keep legacy backups readable.

Validate the entire file before confirmation. Reject invalid or unsupported
files without changing data. Preview each included collection and its count.
Older exports sometimes represented omitted collections as empty lists.
Leave empty collections unchecked unless the user explicitly selects them.

Replace only the selected local collections, all in one transaction. Selecting
an empty collection clears it after confirmation. Preserve omitted collections.

For a linked device, follow [backup import](household-sync.md#backup-import).
A replacement phone can retrieve current household data. A separate export
is needed to recover an earlier version.

## Release acceptance

Follow the [release checklist](../RELEASE.md) for builds and publication.
Check these flows on physical Android and iOS devices, including a mixed
household. Record the results separately for each platform.

- Upgrade populated supported schemas, including v2. Verify card numbers,
  formats, usage counts, active and completed items, and offline operation.
- Scan, manually enter, display and copy a card. Check camera denial,
  readable fallback, small screens and larger text in both languages.
- Restore legacy, partial and empty exports. Verify cancellation and invalid
  files leave local and household data unchanged.
- Create a household, sign in and join by QR and an external invitation link
  with the app closed and open. Test expired links and closed registration.
- Interrupt first sync and import, restart offline, reconnect and verify
  that edits survive and imports do not duplicate or silently remove data.
- Exercise simultaneous edits, refused uploads, missed updates, sign-out,
  remote disconnection and account deletion. Verify retained local copies.
- Before shipping [recovery safeguards](household-sync.md#recovery-and-reconciliation),
  test a delayed retry and a server restore with newer data on the phone.
  Verify that recovery preserves local changes.
