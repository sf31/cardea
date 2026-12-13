# Cardea product requirements

Cardea helps people prepare a shopping list and present loyalty cards at
checkout. Keep both tasks quick and reliable on Android and iOS, even without
a connection. The app is currently free and ad-free.

This document defines the product goals and acceptance criteria. The
[household workflows](features/household-sync.md) define sync decisions and
identify remaining work. The published app stores data locally. Household
sync is in development and has no production accounts yet.

## Everyday use

- **Cards.** Scan or type a card number, choose a format and color, edit,
  search by name, and sort alphabetically or by local usage. Preserve the
  exact barcode, including leading zeros. Show a readable, copyable value
  even if the barcode cannot be drawn.
- **Shopping.** Keep one list. Support quick entry, renaming, checking off
  purchases and returning completed items to the list. Keep completed items
  until explicitly removed. Individual deletion is planned. Today users can
  only clear completed items together.
- **Preferences.** Support English and Italian, light and dark themes, and
  portrait use. Keep preferences and card usage counts specific to the device.

## Privacy and ownership

- The wallet, list and manual backups work without an account or a server.
  Upgrading an existing installation must never enable sync or upload data.
- No tracking, analytics or telemetry. Explain what leaves the device and
  who can read it before the user connects.
- One trusted household shares all cards and one list. Every linked device
  can edit them. No private subsets, per-person roles or primary device.
- Support self-hosting. Offer the official service as the default choice
  within optional sync once available. The operator controls registration
  according to capacity.

## Preventing accidental loss

Preserve existing data through [database upgrades](database-schema.md).
Explain the scope of a destructive action before confirmation, including
whether other phones are affected. A failed operation must identify any
partial result. Never report a failed save as successful.

Clearing completed items targets only the items shown as completed when
the action began. Exclude items restored before deletion and any newly
completed items. A delayed offline deletion can still win over a remote
edit under the current protocol. See [everyday sync](features/household-sync.md#everyday-sync).

## Manual backup and restore

Export cards, shopping items including completed ones, or both to a readable
JSON file. Explain that anyone with the file can read it. Exclude account
credentials, sessions and sync metadata. Keep legacy backups readable.

Validate the entire file before confirmation. Preview included collections
and counts. An omitted collection stays untouched. An explicitly empty
collection clears that local collection only after confirmation. Reject
invalid or unsupported files without changing data. Commit the selected
collections together or leave both unchanged.

For a linked device, follow [backup import](features/household-sync.md#backup-import).
A replacement phone can retrieve current household data. A separate export
is needed to recover an earlier version.

## Release acceptance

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
- Before enabling recovery features, test a delayed retry and a server
  restore with newer data on a phone. Verify the recovery choices preserve it.

See the [release checklist](../RELEASE.md) for build and publication steps.
