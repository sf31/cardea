# Household sync

Status: implemented in the app (phases 1–8), not yet released.
The server and its API contract live in the separate cardea-sync project
(`docs/api-v1.md` there is the source of truth for the protocol).

## What it does

Sync is optional. Without it Cardea stays fully local and needs no account.

- One household account per email address. Everyone in the household shares
  its password and sees the same loyalty cards and shopping list.
- The user enters the address of a cardea-sync server; the app has no built-in
  server. The app checks the server's protocol version before signing in.
- A device joins by signing in, or by scanning an invitation QR code or opening
  an invitation link (`cardea-sync://link?server=…&code=…`) from a device
  that is already linked. Invitations are single-use and expire.
- The Sync screen lists the household's devices. Each device can rename
  itself; disconnecting another device asks for the password.
- Account actions: change password (optionally signing out the other devices),
  change email (confirmed with an emailed code when the server verifies
  addresses), reset a forgotten password from the sign-in screen, and delete
  the household account. Leaving, being signed out, or deleting the account
  never removes data from the device.
- The server operator can read the synced cards and shopping list: there is no
  end-to-end encryption. The README says so.

## How sync behaves

- Every change is saved locally first and queued; the app works offline.
- While the app is open, it keeps a live connection, uploads queued changes
  in batches and applies other devices' changes as they arrive. In the
  background the connection closes; the app catches up when it is reopened.
  There is no background sync and no notifications.
- Edits carry only the fields that changed. The server applies edits in the
  order it receives them, so the last change to a field wins. Deleting wins
  over a later edit of the same entry.
- A change the server refuses (for example, the household reached its entry
  limit) stays on this device. The Sync screen lists it with the reason and
  offers Retry or Use household version.
- A thin strip above the bottom navigation bar appears only when sync needs
  attention: offline, refused changes, a first-sync choice, or an incompatible
  server.

## First sync

Decided separately for cards and for the shopping list:

- This device has none: it takes the household's.
- The household has none: this device's entries are uploaded under new IDs.
- Both have entries: the user chooses **Merge** or **Use household data**.
  Nothing changes before they confirm, and removing local entries asks again.
  - Items match by name, ignoring case and extra spaces. A match stays on the
    list if either copy still needs buying.
  - Cards match when name, barcode and barcode format are all equal; the
    household's copy is kept. Cards that share only some of these ask the
    user: add mine too, edit then add, or discard mine.
  - Merging never changes the household's cards.

## Known gaps

- The v1 server accepts only some barcode formats. Cards in the formats the
  server lacks (`unknown`, MaxiCode, Micro QR and the DataBar family) are
  refused and kept on the device until the server's format list is extended.
- Verified on Android builds and against a live server with two simulated
  devices; not yet tried on a physical phone, and the invitation link has not
  been opened from another app on a device.

## Code map

- `lib/data/sync/`: API client (`sync_api.dart`), live connection, session
  storage, local sync store (`sync_store.dart`, tables in
  `docs/database-schema.md`), first-sync rules (`first_sync.dart`).
- `lib/ui/sync/`: sync engine, account view model and the sync screens.
