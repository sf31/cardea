# Cardea

> A private, offline-first loyalty card wallet and grocery list manager

Store loyalty cards and manage your grocery list offline, without an account.
By default, Cardea keeps your data on your device. Cardea has no tracking
or analytics. You can export your own JSON backup from Settings.

## Household sync (optional)

**Pre-release.** The development build can share all loyalty cards and one
shopping list across a household through a trusted
[cardea-sync](https://github.com/sf31/cardea-sync) server.

- In **Settings → Sync**, tap **Turn on sync**, then create a household
  account or sign in. Add more phones with an invitation QR code or link.
  **Use my own server** connects to a self-hosted server instead.
- Changes are saved on the phone first and sync while the app is open.
- Deletions sync too. Signing out or deleting the account keeps your data on the phone.
- Synced data is not end-to-end encrypted: whoever runs the server can read
  the synced cards and shopping list.

When importing a JSON backup, review the counts and select what to replace
on this device. Empty collections start unchecked. If linked, open
**Settings → Sync** to combine the import with the household when online.
See the [sync workflows and known gaps](docs/features/household-sync.md).

See [product requirements](docs/requirements.md) for the intended behavior
on Android and iOS.

## Installation

Download from Google Play Store

[<img src="https://play.google.com/intl/en_us/badges/images/generic/en_badge_web_generic.png" alt="Get it on Google Play" height="70">](https://play.google.com/store/apps/details?id=im.fede.cardea)

### Build from Source

```bash
# Clone the repository
git clone https://github.com/sf31/cardea.git
cd cardea

# Install dependencies
flutter pub get

# Run on Android
flutter run

# Build an installable APK
flutter build apk --release
```

## Contributing & Support

Contributions, feedback, and bug reports are always welcome!
If you’d like to suggest a feature, report an issue, or contribute code, please open an issue.

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.
