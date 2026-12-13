# Shopping lists and sync

Status: superseded by [Household sync](household-sync.md), which syncs all
cards and the shopping list through one household account. Kept as the record
of the earlier per-list sharing design; nothing below was implemented.

## Goal and boundaries

Share shopping lists with partners or other people, including while apart.
Cardea remains free, without ads, privacy-conscious, and offline-first. Hosting
cost is the primary concern; low implementation complexity and predictable
behavior are priorities.

- Support multiple private and shared lists. Migrate the current shopping list
  into the first private list, preserving its items.
- Private lists and loyalty cards remain local. Sharing is explicit and optional.
- A server stores shared state so participants need not be online together.
- Use authenticated HTTPS/WebSocket access. No end-to-end encryption in the
  first version: the operator can technically read shared data. Do not claim
  otherwise. Avoid tracking and logging list/item contents.
- No notifications or background sync in the first version.

## Lists, membership, and invitations

- Each installation has an anonymous identity with securely stored credentials;
  no user-facing account is required.
- Any participant can edit items, rename the list, and invite others through an
  expiring link or QR code. Joining adds a list without merging or discarding
  existing lists.
- Participants have equal privileges; no owner role.
- Participants can leave themselves, but cannot remove others or delete the
  shared list for everyone in the initial version.
- Leaving removes the list locally and ends membership. Other participants
  retain access. Making a private copy was mentioned as a possible later action,
  not a committed first-version feature.
- Reinstallation/device replacement requires re-invitation by an existing
  participant. Private data recovery relies on backup/restore. There is no
  account-based recovery if all participants lose access.

## Sync pipeline

1. Save an edit locally immediately and persist a pending operation. Local use
   must work without a network connection.
2. While the app is in the foreground, maintain a WebSocket connection, including
   when viewing loyalty cards. Send pending operations and receive live updates.
3. The server checks membership, processes operations against shared state,
   acknowledges accepted operations, and broadcasts updates to participants.
4. Keep operations pending until acknowledged. Retries must not apply an
   operation twice or create duplicate items.
5. On opening/reconnecting, submit pending operations and catch up with server
   state. Live messages alone do not recover missed updates. Exact ordering,
   revision tracking, and reconciliation remain implementation design work.
6. Release the connection on backgrounding; retry connection failures while in
   the foreground. Correctness must also tolerate abrupt process termination.

Shared lists show minimal feedback: syncing, up to date, offline, and pending
changes as applicable. “Up to date” means server acknowledgement and catch-up,
not confirmation that another participant has opened the list. Private lists
have no sync status.

## Agreed conflict behavior

No conflict dialogs. Send field-specific operations rather than replacing the
whole list or overwriting unrelated item fields.

| Concurrent actions | Result |
| --- | --- |
| Add different items | Keep both |
| Independently add the same name | Keep separate items; no name-based deduplication |
| Both complete an item | It stays completed |
| Rename and complete an item | Preserve both changes |
| Rename the same item differently | Last operation accepted by the server wins |
| Complete versus uncomplete | Last operation accepted by the server wins |
| Delete versus edit | Deletion wins; stale edits cannot recreate the item |

Completion operations set a desired state, rather than toggling server state.
“Clear completed” deletes only the specific completed items visible to the user
at the time of the action. Server acceptance order is authoritative, not phone
timestamps: an older offline edit delivered later can win for the same field.

## Server retention

- Keep shared lists while they have participants; do not silently expire inactive
  lists. Uninstalls without leaving can therefore leave abandoned data.
- Delete a list, its items, and invitations when the final participant leaves.
- Retain memberships/authentication data while needed for access; invitations
  until used, expired, or revoked.
- No user-visible edit history. Retain technical sync records only as needed for
  safe retries/reconnection. Cleanup must preserve deletion and retry guarantees;
  the mechanism and retention periods are not yet designed.
- Leaving revokes server access when processed; it cannot remotely erase copies
  already downloaded onto offline devices. Offline leave behavior remains open.

## Hosting discussion — no selection made

Local Wi-Fi/Bluetooth and relay-only P2P were considered and set aside for this
workflow: devices must overlap in availability, mobile background execution is
restricted, and users need updates while apart. Shared server state was chosen.

Cloudflare Workers/Durable Objects, Firebase/Firestore, and AWS were discussed.
The assistant provisionally favored Cloudflare for a small custom WebSocket
service; the user has not selected it. AWS was discussed as another scalable
option. Keep the design and app-facing protocol provider-agnostic.

Free allowances may support an initial release but are not a permanent cost
guarantee. Paid scaling, usage estimates, abuse limits, and spending controls
still need evaluation. Whether sync may stop at a strict free allowance has
not been agreed. Recheck current provider documentation before choosing or
estimating costs; no provider account or infrastructure should be assumed.

## Existing implementation and next steps

The app uses Provider viewmodels → repositories → SQLite (`myapp.db`, schema
version 2), with one shopping-items table and no list/membership identity.
Items already have UUIDs, update timestamps, and completion timestamps.

Relevant code: `lib/data/services/database.service.dart`,
`lib/data/repositories/generic.repository.dart`,
`lib/ui/shopping-list/shopping_item.viewmodel.dart`, and
`lib/ui/settings/widgets/import_export_data.dart`.

Current deletes are permanent; repository writes/restores restamp timestamps;
viewmodels can retain earlier timestamps. Export reads viewmodel data, and
restore replaces selected tables transactionally. These flows need deliberate
adaptation, not reuse as a sync protocol. Define how backups treat multiple
lists and shared-list restore, without exporting device credentials.

Resume with hosting/cost decisions, then define schema migration, protocol,
membership lifecycle, invitation details, and implementation stages. Preserve
existing production data and backup compatibility; see
[database schema](../database-schema.md). The separate
[automatic local backup proposal](../automatic-local-backup-plan.md) is not the
sync design.

Before implementation, follow `AGENTS.md`: propose scope/approach/validation and
obtain explicit agreement. Dependency changes require explicit approval; Git
mutations are prohibited. After code changes, run Flutter analysis and tests,
plus targeted migration, offline/reconnect, retry, and concurrent-edit checks.
