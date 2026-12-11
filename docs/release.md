# PodFlow 1.0 release

The GitHub Actions workflow in `.github/workflows/release.yml` builds the currently available release artifacts on native runners. It runs tests and static analysis first. Pushing a `v*` tag builds the packages and publishes a GitHub release containing those artifacts. To retry a failed build without moving its version tag, push a `release-vX.Y.Z-retry-N` helper tag; the workflow publishes its artifacts to the matching existing `vX.Y.Z` release tag. `workflow_dispatch` can be used to exercise the Windows/Linux packaging without publishing a release.

The workflow pins Flutter 3.50.1 to match the current project toolchain. Update the version in `pubspec.yaml` and the workflow together when changing the release toolchain. Increase the Android version code for every subsequent Android release.

## Artifacts

| Platform | Artifact |
| --- | --- |
| Windows x64 | Inno Setup installer |
| Windows ARM64 | Inno Setup installer |
| Linux x86_64 | AppImage and Flatpak |
| Linux ARM64 | AppImage and Flatpak |

Flutter no longer supports 32-bit x86 Linux desktop builds. Linux targets are therefore x86_64 and ARM64 only. The Flatpak package uses the GNOME 51 runtime, which users obtain from Flathub. The AppImage bundles the Flutter app but relies on the host's compatible glibc and GTK 3 libraries.

Android APK, macOS DMG, and iOS/iPadOS IPA builds are intentionally excluded from this release while their required signing secrets and certificates are unavailable. The iOS/iPadOS package will be a single universal, ad-hoc IPA for direct installation, requiring a profile with all target device UDIDs; it is not an App Store package.

The Windows installers are not Authenticode-signed yet and may trigger SmartScreen warnings. The AppImage and Flatpak artifacts are also not cryptographically signed by this workflow.

## GitHub Actions secrets

The following secrets are prerequisites for enabling the deferred signed builds. They are not required by the current Windows/Linux-only release workflow. The workflow never generates, prints, or stores private signing material in the repository.

### Android

- `ANDROID_KEYSTORE_BASE64`: Base64-encoded release keystore.
- `ANDROID_STORE_PASSWORD`: Keystore password.
- `ANDROID_KEY_ALIAS`: Signing key alias.
- `ANDROID_KEY_PASSWORD`: Signing key password.

Keep the Android keystore and its passwords backed up securely. The same key is required to sign upgrades to an existing installation. The Android Gradle release build intentionally fails if the keystore is absent or any signing value is missing.

### macOS

- `APPLE_DEVELOPER_ID_P12_BASE64`: Base64-encoded Developer ID Application certificate, including its private key.
- `APPLE_DEVELOPER_ID_P12_PASSWORD`: Password used to export the certificate.
- `APPLE_NOTARY_API_KEY_BASE64`: Base64-encoded App Store Connect API `.p8` key.
- `APPLE_NOTARY_KEY_ID`: API key ID.
- `APPLE_NOTARY_ISSUER_ID`: App Store Connect issuer ID.

The planned macOS package requires Developer ID signing and notarization; both the app and DMG must be notarized and stapled before distribution.

### iOS and iPadOS

- `APPLE_TEAM_ID`: Apple Developer team ID.
- `IOS_DISTRIBUTION_P12_BASE64`: Base64-encoded Apple Distribution certificate, including its private key.
- `IOS_DISTRIBUTION_P12_PASSWORD`: Password used to export the certificate.
- `IOS_ADHOC_PROFILE_BASE64`: Base64-encoded ad-hoc provisioning profile containing the matching bundle ID, signing certificate, and registered device UDIDs.

The iOS and macOS certificates/profiles are separate. The ad-hoc IPA is not suitable for App Store submission or installation on devices absent from the profile.

For base64 encoding, use a trusted local machine and store the result directly in GitHub repository secrets. Do not paste certificates, private keys, keystores, passwords, or provisioning profiles into chat or commit them.

## Before publishing 1.0

1. Keep the existing placeholder app icons for this release, as requested.
2. Review third-party license and attribution obligations for packaged dependencies, especially the Linux Media Kit/audio libraries.
3. Decide whether to add Authenticode signing for Windows and signing for Linux artifacts before public distribution.
4. Push a version tag such as `v1.0.0` and wait for every included workflow job to pass.
5. Install and smoke-test each included artifact on its target platform, then verify the published GitHub release.

Linux and Windows ARM64 packages cannot be built on the current Windows x64 workstation; the workflow delegates them to native GitHub-hosted runners. Flutter 3.50.1 does not publish prebuilt ARM64 host SDK archives, so those runners bootstrap from the exact 3.50.1 Flutter source tag instead. The deferred Android, macOS, and iOS/iPadOS packages require the signing material described above before their build jobs can be enabled.
