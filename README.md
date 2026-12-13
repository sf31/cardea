# Cardea

> A private, offline-first loyalty card wallet and grocery list manager

Cardea is a simple mobile app for storing loyalty cards and managing your grocery list.
No account required, no data collection, tracking, or analytics — just a straightforward tool to
help you stay organized while keeping all your data on your device.

## Household sync (optional)

Cardea works without any account. If you want, a household can keep the same
loyalty cards and shopping list on several phones through a
[cardea-sync](https://github.com/sf31/cardea-sync) server that you or someone
you trust runs:

- In **Settings → Sync**, enter the server's address, then create a household
  account or sign in. Add more phones with an invitation QR code or link.
- Changes are saved on the phone first and sync while the app is open.
- Signing out or deleting the account keeps your data on the phone.
- Synced data is not end-to-end encrypted: whoever runs the server can read
  the synced cards and shopping list.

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
