# Household sync

These workflows cover optional sync. See the [product requirements](requirements.md)
for scope, [implementation gaps](#implementation-gaps) for known limitations
and the [server API contract](https://github.com/sf31/cardea-sync/blob/master/docs/api-v1.md)
for protocol details.

## Connecting

- In **Settings → Sync**, show a brief introduction. **Learn more** explains
  [sharing and privacy](requirements.md#privacy-and-ownership), offline
  changes and what stays on the device.
- **Turn on sync** uses Cardea at `https://cardea-api.fede.im`. Hide the
  hosted address and technical details. Offer **Create a household**, **Join a household** and
  **Sign in**.
- **Use my own server** accepts a custom address. Show its full address,
  version, protocol compatibility, features and limits. Keep these details
  available after sign-in. Never switch an existing session to another server.
- Check compatibility before collecting credentials. Show custom destinations
  in full before registration, sign-in or invitation acceptance. Distinguish
  outages from closed registration, which still permits sign-in and invitations.
- Use one shared email and password per household. Follow the server's email
  verification and recovery settings. Suggest an editable device name.
- Require the household password for sensitive actions, including creating
  a single-use invitation. To join, scan its QR code or open the link and
  confirm the destination. Joining requires no household password.

## First sync

Fetch current household data before uploading. Decide separately for cards
and shopping items. Apply the same rules when rejoining after disconnection.

| Local collection | Household                                                                              | Action                                      |
|------------------|----------------------------------------------------------------------------------------|---------------------------------------------|
| Empty            | Any                                                                                    | Download the household collection.          |
| Has data         | Created on this device during this connection, both collections empty at revision zero | Upload local entries as new copies.         |
| Has data         | Any other case, including a previously emptied collection                              | Ask whether to merge or use household data. |

Sign-in, invitations, recovery and restored sessions always require review
when local data exists. If the household collection is empty during review,
leave both choices unselected. Warn that merging can bring back deleted entries.

- **Merge** keeps household cards and adds unrelated local entries.
- **Use household data** replaces the local collection, even if the household
  copy is empty. Show how many local entries will be removed and require
  explicit confirmation.

Never replace the entire household when joining.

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
  together before upload. If interrupted before this commit, ask again.
  After commit, resume queued edits with the same IDs.

## Backup import

Apply the [manual restore checks](requirements.md#manual-backup-and-restore).
On a linked device, pause sync for the selected collections. Account for
pending, in-flight and refused edits. Explain what could be lost and let
the user cancel or export unsent work before replacing local data.

Treat the confirmed import as a fresh local start. Never translate missing
entries into household deletions. Preserve queued work for omitted collections.

Reconcile restored collections through [first sync](#first-sync). Keep the
import pending across offline restarts. Cancelling review leaves the local
import intact and its upload paused.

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
  household. Follow the [destructive action rules](requirements.md#preventing-accidental-loss).

## Devices and accounts

List linked devices. Allow each device to rename itself, disconnect one
or all other devices, change the household email or password, reset a
forgotten password when supported, or delete the household. Explain which
sessions each action ends.

- Changing the password keeps the current session. Offer to disconnect
  other devices by default. Invalidate outstanding invitations and
  recovery codes.
- Resetting a forgotten password invalidates all existing sessions,
  outstanding invitations and pending recovery codes.
- Disconnecting all other devices also invalidates outstanding invitations.
- Allow local sign-out even offline. Warn about unsent work and explain
  that offline sign-out may leave a session listed on the server.

On sign-out, revocation, expiry or account deletion, retain visible local
data and clear sync metadata.

Account deletion removes server data for everyone. It cannot erase
downloaded copies. If account access is lost, local data can seed a
new household.

## Implementation gaps

### First sync and merging

- Another device can change household data between the final preview
  check and upload. V1 cannot prevent this race.
- Merge previews do not yet count all consolidated duplicates.

### Destructive actions

- Shared deletion warnings and sign-out warnings need improvement.
- The app selects completed items after confirmation. Changes while the
  dialog is open can affect which items get deleted. See the
  [required selection rules](requirements.md#preventing-accidental-loss).

### Recovery and reconciliation

- The server remembers processed edits for 30 days. An uncertain retry
  beyond that window can overwrite newer household data. Compare current
  household data before replaying such an edit.
- Restoring an older server backup can cause devices to install outdated
  snapshots. A detected restore should pause sync and offer reconciliation
  while preserving local data.
- At the device limit, a household without accessible devices or email
  recovery can be locked out.

See the [server development plan](https://github.com/sf31/cardea-sync/blob/master/docs/plan.md)
for proposed protocol improvements.

### Compatibility

- Current v1 supports the scanner formats, including unknown. Older servers
  can refuse some formats. A stored format may still need a text fallback.
