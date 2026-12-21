# PodFlow 1.0.x release

The current native release is **v1.1.0**.

The GitHub Actions workflow in `.github/workflows/release.yml` builds the available native release artifacts on native runners. It runs tests and static analysis first. Pushing a `v*` tag builds the packages and publishes a GitHub release containing those artifacts. To retry a failed build without moving its version tag, push a `release-vX.Y.Z-retry-N` helper tag; the workflow publishes its artifacts to the matching existing `vX.Y.Z` release tag. `workflow_dispatch` can be used to exercise the Windows/Linux packaging without publishing a release.

The workflow in `.github/workflows/pages.yml` builds and deploys the client-side Flutter web app to GitHub Pages on pushes to `main`. It uses the repository name as the Pages base path and sets up the SQLite WebAssembly worker and binary during the build. Enable **Settings → Pages → Build and deployment → GitHub Actions** in the repository if Pages has not been configured yet.

The workflow pins Flutter 3.50.1 to match the current project toolchain. Update the version in `pubspec.yaml` and the workflow together when changing the release toolchain. Increase the Android version code for every subsequent Android release.

## Artifacts

| Platform | Artifact |
| --- | --- |
| Windows x64 | Inno Setup installer |
| Windows ARM64 | Inno Setup installer |
| Linux x86_64 | AppImage and Flatpak |
| Linux ARM64 | AppImage and Flatpak |
| Android | Signed APK split builds and Android App Bundle |
| Web | Static Flutter app hosted on GitHub Pages |

Flutter no longer supports 32-bit x86 Linux desktop builds. Linux targets are therefore x86_64 and ARM64 only. The Flatpak package uses the GNOME 51 runtime, which users obtain from Flathub. The AppImage bundles the Flutter app but relies on the host's compatible glibc and GTK 3 libraries.

Android APK/App Bundle builds require the repository signing secrets listed below. For `v*` and `release-v*` tags, the release workflow fails instead of publishing a release without signed Android packages. Workflow dispatch runs may skip Android packaging when signing secrets are absent. Native macOS, iOS, and iPadOS builds are not planned upstream; a community fork with Apple Developer signing access can provide them.

The Windows installers are not Authenticode-signed yet and may trigger SmartScreen warnings. The AppImage and Flatpak artifacts are also not cryptographically signed by this workflow.

## GitHub Actions secrets

The following secrets are prerequisites for enabling a signed Android build. They are not required by the current release workflow. The workflow never generates, prints, or stores private signing material in the repository.

### Android

- `ANDROID_KEYSTORE_BASE64`: Base64-encoded release keystore.
- `ANDROID_STORE_PASSWORD`: Keystore password.
- `ANDROID_KEY_ALIAS`: Signing key alias.
- `ANDROID_KEY_PASSWORD`: Signing key password.

Keep the Android keystore and its passwords backed up securely. The same key is required to sign upgrades to an existing installation. The Android Gradle release build intentionally fails if the keystore is absent or any signing value is missing.

For base64 encoding, use a trusted local machine and store the result directly in GitHub repository secrets. Do not paste certificates, private keys, keystores, passwords, or provisioning profiles into chat or commit them.

## Release checklist

1. Set the new application version in `pubspec.yaml` and update `README.md`, `README.de.md`, and `docs/release.md` to reference the matching release tag.
2. Run `flutter test` and ensure `test/release_metadata_test.dart` confirms that the version references are synchronized.
3. Keep the existing placeholder app icons until replacement artwork is available.
4. Review third-party license and attribution obligations for packaged dependencies, especially the Linux Media Kit/audio libraries.
5. Decide whether to add Authenticode signing for Windows and signing for Linux artifacts before public distribution.
6. For a new native release, push its version tag (for example, `v1.0.4`) and wait for every included workflow job to pass.
7. Install and smoke-test each included artifact on its target platform, then verify the published GitHub release.
8. For the web app, use Edge or Vivaldi on desktop and test a phone/tablet-sized viewport. Confirm IndexedDB data survives reloads; clear browser site data to reset it.

Linux and Windows ARM64 packages cannot be built on the current Windows x64 workstation; the workflow delegates them to native GitHub-hosted runners. Flutter 3.50.1 does not publish prebuilt ARM64 host SDK archives, so those runners bootstrap from the exact 3.50.1 Flutter source tag instead. The web app stores its SQLite database in IndexedDB and preferences in browser storage. It runs without a server-side backend, but RSS and search requests require CORS permission from their providers; streaming also requires an internet connection. Offline audio downloads are not available in the web build.
