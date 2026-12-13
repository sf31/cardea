# Household sync

**Pre-release.** These are the required user workflows. The
[implementation gaps](#implementation-gaps) below distinguish the current
build from the target. For product scope see [requirements](../requirements.md).
The separate cardea-sync repository owns the protocol in `docs/api-v1.md`.

## Connecting

- Explain that all cards and shopping items, including completed ones, will
  be shared. The operator can read them. V1 has no end-to-end encryption.
- Signed out, Sync shows a short introduction, **Learn more** (sharing,
  offline changes, what stays local, privacy) and one **Turn on sync**
  button. It uses **Cardea** at `https://cardea-api.fede.im` and never names
  a server. **Turn on sync** offers **Create a household**, **Join a
  household** and **Sign in**.
- **Use my own server** accepts a self-hosted address and shows what the
  server reports: address, server version, sync protocol against the app's,
  features and limits. Show custom destinations in full before sign-in,
  registration or invitation acceptance. Signed in, only a self-hosted
  account shows its server, with the same details. Existing sessions keep
  their server.
- Check compatibility before collecting credentials. Distinguish an outage
  from closed registration. Keep sign-in and invitations available when only
  registration is closed. Never switch servers silently.
- Create one account with a shared email and password, sign in, or accept
  a single-use invitation by QR or link. Confirm the destination before
  claiming an invitation. Suggest an editable device name.
- Follow the server's email verification and password recovery capabilities.
  Require the shared password for invitations and sensitive account actions.

## First sync

Fetch current household data before uploading. Decide separately for cards
and shopping items. Apply the same rules when rejoining after disconnection.

| Device | Household | Action |
| --- | --- | --- |
| Empty | Any | Download the household collection. |
| Has data | Just created by this device and still empty | Upload local entries as new copies. |
| Has data | Existing, including a collection emptied by deletion | Ask whether to merge or use household data. |

Only the first connection after successful registration can upload
automatically. Both household collections must still be empty at revision
zero. Sign-in, invitations, recovery and restored sessions require review
when local data exists. After interruption before the local commit, ask
again. After commit, resume the queued edits with their original IDs.

For a populated local collection and an empty household collection, leave
both choices unselected. Warn that merging can bring back previously
deleted content. Never replace the entire household on join.

**Merge** preserves household cards and imports unrelated local entries.
**Use household data** replaces the local collection with the household
copy, which may be empty. Show how many local entries will be removed and
require explicit confirmation before removal.

### Matching and confirmation

- Compare names ignoring case and extra whitespace. A matching card also
  needs the exact barcode and format. Keep the household color and local
  usage count. For conflicting IDs, matching names or matching barcode and
  format without an exact match, show both names, values and formats. Offer
  to add the local copy, edit then add, or discard the local copy.
- Match shopping items by normalized name during merge. Keep the household
  ID and name. If either copy is still needed, keep it active. Include
  unmatched completed items for reuse. Show any duplicate consolidation
  in the preview. Ordinary sync treats different IDs separately.
- Stage edits until confirmation. Cancelling leaves the original data intact.
  Recheck local and household data before applying the preview. Recompute
  affected choices when either changed and ask again if the outcome differs.
- Save the confirmed plan, imported entries with fresh IDs and queued changes
  together before upload. Resume interrupted uploads with the same IDs.

## Backup import

The preview shows the count for each collection present in the file.
Older exports could encode omitted collections as empty lists. Keep empty
collections unchecked unless the user explicitly selects them.
A JSON restore is a fresh local start for the selected collections.
Follow the [manual restore checks](../requirements.md#manual-backup-and-restore).
While linked, pause normal sync for the affected data. Account for pending,
in-flight and refused edits before replacing anything. Explain unsent work
at risk and let the user cancel or export it first.

Never turn entries absent from the file into household deletions. Preserve
omitted collections and their queued work. After local replacement, reconcile
the selected collections through [first sync](#first-sync) with the existing
household. An offline import must remain pending across restarts until that
comparison is possible. Cancelling reconciliation keeps the confirmed local
import separate and pauses its upload.

## Everyday sync

Save changes locally first. Sync while the app is open. Catch up after
reopening or reconnecting. No background sync or push notifications.
Different fields combine. The last change processed for a field wins, even
if written offline earlier. Deleting an entry wins over later edits to its ID.

- Show **Up to date** only after catch-up and acknowledgement, with no pending
  or refused work. It says nothing about whether another phone has opened
  the app. Show a compact warning when offline or when action is needed.
- Show refused changes and their reasons even after an offline restart.
  Keep later corrections with them while unrelated work continues to sync.
  Retry a creation with all fields, an edit with only the changed fields,
  or a deletion for the whole household. Offline retries wait for reconnection.
- Confirm before discarding local work. **Restore household version** undoes
  a refused edit or deletion using the last household copy saved here.
  Without a household copy, **Delete local copy** warns that the only copy
  may be lost. If either version changes during confirmation, ask again.
- If another phone deletes an entry with a refused edit, keep the local copy
  available. Sharing it again requires adding a new entry because deleted IDs
  cannot be reused.
- Explain that card deletion and clearing completed items affect the whole
  household. Follow the [destructive action rules](../requirements.md#preventing-accidental-loss).
- If delivery was uncertain beyond the server's retry window, compare with
  current household data before replaying an edit that could overwrite newer
  work. A detected server restore should pause sync and offer reconciliation
  while preserving the local copy. Both safeguards are pending.

## Devices and accounts

List linked devices. Each device can rename itself. Allow disconnecting
one or all other devices, changing email or password, resetting a forgotten
password when supported and deleting the household. Explain which sessions
each action ends. Offer to disconnect others by default on password change.

Allow local sign-out even offline. Warn about unsent work and explain that
offline sign-out may leave a session listed on the server. On sign-out,
revocation, expiry or account deletion, retain visible local data and clear
sync metadata. Account deletion removes server data for everyone. It cannot
erase downloaded copies. If account access is lost, local data can seed a
new household.

## Implementation gaps

- First sync checks the latest household snapshot before applying decisions
  and verifies local data in the same transaction as the changes. V1 cannot
  prevent a concurrent household edit between that check and upload.
  Duplicate consolidation counts still need work.
- Shared deletion warnings, completed-item selection and sign-out warnings
  need work.
- V1 can replay late retries and install older snapshots after server restore.
  At the device limit, a household without accessible devices or email
  recovery can be locked out. See `cardea-sync/docs/plan.md`.
- Current v1 supports the scanner formats, including unknown. Older servers
  can refuse some formats. A stored format may still need a text fallback.
- Android builds and two simulated devices against a live server were
  previously checked. Physical Android and iOS verification, including
  invitation links from other apps, remains outstanding.
