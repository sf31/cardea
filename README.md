# Cardea

> A free, open-source loyalty card wallet and shopping list.
> Offline-first, ad-free, with optional household sync.

Store loyalty cards and manage your shopping list offline, without an account.
By default, Cardea keeps your cards and list on your device. You can export
a JSON backup from Settings.

[Website](https://cardea.fede.im) · [Google Play](https://play.google.com/store/apps/details?id=im.fede.cardea) · [Privacy](https://cardea.fede.im/privacy/)

## Household sync (optional)

Sync your loyalty cards and shopping list across devices.

Use Cardea's hosted service or self-host your own
[cardea-sync](https://github.com/sf31/cardea-sync) server.

- In **Settings → Sync**, tap **Turn on sync**, then create a household
  account or sign in. Add more devices with an invitation QR code or link. **Use my own server**
  connects to a self-hosted server instead.
- Changes are saved on the device first and sync while the app is open.
- Deletions sync too. Signing out or deleting the account keeps your data
  on the device.
- Synced data is not end-to-end encrypted. Whoever runs the server can
  read the synced cards and shopping list.

When importing a JSON backup, review the counts and select what to replace
on this device. Empty collections start unchecked.

If linked, open **Settings → Sync** to combine the import with the household when online.
See the [sync workflows and known gaps](docs/household-sync.md).

See [product requirements](docs/requirements.md) for the intended behavior
on Android and iOS.

## Installation

[<img src="https://play.google.com/intl/en_us/badges/images/generic/en_badge_web_generic.png" alt="Get it on Google Play" height="70">](https://play.google.com/store/apps/details?id=im.fede.cardea)

Alternatively, download the signed Android APK from
[GitHub Releases](https://github.com/sf31/cardea/releases/latest).
The APK uses the same signing certificate as the Google Play release.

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

- [Report a bug or suggest a feature](https://github.com/sf31/cardea/issues)
- [Visit the website](https://cardea.fede.im)
- [Frequently asked questions](https://cardea.fede.im/faq/)

When reporting a bug, please include your device model, Android version,
Cardea version, and steps to reproduce the issue.

## Privacy

Cardea has no ads and implements no tracking or analytics of its own.

On Android, barcode scanning uses Google ML Kit, which collects
diagnostic and usage metrics. Camera images and scanned barcode
contents are processed locally and are not sent to Google.

[ML Kit data collection](https://developers.google.com/ml-kit/android-data-disclosure)

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.
