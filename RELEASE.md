# Release Workflow

`pubspec.yaml` is the single source of truth for app versioning. For example:

```yaml
version: 2.0.0+2
```

- `2.0.0` is the public version shown by Android and iOS.
- `+2` is the build number. Increase it for every Play Store / App Store upload.
- Keep Android and iOS on the same version and build number.

The version and build numbers in this guide are illustrative. Replace them with the
intended release values; do not reset the build number when changing the public
version.

## Store release

1. Update `version:` in `pubspec.yaml`.
2. Run:

   ```sh
   dart format lib test
   flutter analyze
   flutter test
   ```

3. Review the changes, stage the intended release files, and commit the release
   (replace `2.0.0` with the actual version):

   ```sh
   git commit -m "chore: release 2.0.0"
   ```

4. Confirm the working tree is clean:

   ```sh
   git status --short
   ```

5. Build the store artifacts. Check Android release signing first.
   Gradle falls back to the debug key if the release signing configuration
   is incomplete.

   ```sh
   flutter build appbundle --release
   flutter build ipa
   ```

6. Run the [Android and iOS acceptance checks](docs/requirements.md#release-acceptance),
   including an upgrade from the previous published version with existing data. Upload the
   artifacts and complete the store validation/review process. If fixes are
   needed, repeat the workflow.

7. After approval, tag the exact commit used for the published build.
   Push that commit and its tag to GitHub. For example, if the release
   commit is still checked out and already pushed:

   ```sh
   git tag v2.0.0
   git push origin refs/tags/v2.0.0
   ```

## Android APK for GitHub Releases

### Download and verify

In Play Console, open **Test and release → Latest releases and bundles**.
Select the published version and build number, then open **Downloads** and
download the **signed universal APK**. Use this file unchanged so GitHub
and Google Play installations share the same signing certificate.

Rename the download to `Cardea-<version>.apk`. From its directory, with
Android SDK Build Tools on your PATH, run:

```sh
apk=Cardea-2.0.0.apk
aapt dump badging "$apk" | grep -E '^(package:|native-code:|application-debuggable)'
apksigner verify --verbose --print-certs "$apk"
```

Stop if any check fails.

- Confirm package `im.fede.cardea`, the release version and build number
  from `pubspec.yaml`, and the expected device architectures.
- Reject any APK marked `application-debuggable`.
- Verify the signature and match the **signer certificate SHA-256 digest**
  to the **App signing key certificate** in [Play Console](https://support.google.com/googleplay/android-developer/answer/9842756).
  The upload key and source stamp have separate fingerprints.

Generate the file checksum after verification. On Linux, run:

```sh
sha256sum "$apk" > "$apk.sha256"
sha256sum -c "$apk.sha256"
```

### Publish

1. [Draft a release](https://github.com/sf31/cardea/releases/new) using the
   existing version tag. Add user-facing changes and any upgrade warnings.
2. Attach the APK and its `.apk.sha256` file. For a stable app release,
   leave **Pre-release** unchecked and select **Latest** if available.
3. Publish and check the [latest stable release](https://github.com/sf31/cardea/releases/latest).
   Download both assets into a fresh directory and rerun the checksum
   check there. Compare the downloaded APK's SHA-256 with the original.
