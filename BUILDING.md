# Building MOVEXA

MOVEXA is a Flutter (Android) app. This guide covers building a local APK for
testing and producing a signed release APK.

## Requirements

- Flutter SDK (stable channel; Dart >= 3.5)
- Android SDK with platform + build tools for `compileSdk` / `targetSdk` 36
- JDK 17 (bundled with recent Android Studio)
- Git

## 1. Get the source

```bash
git clone https://github.com/WItE-LynX/MOVEXA.git
cd MOVEXA
flutter pub get
```

## 2. Configure local values

Copy the example files and fill in your own values. **Never commit the real
files** — they are already listed in `.gitignore`.

| Example file | Copy to | Notes |
| --- | --- | --- |
| `env/dev.example.json` | `env/dev.json` | Build-time defines (TMDB token, service placeholders) |
| `android/key.properties.example` | `android/key.properties` | Release signing (only needed for signed builds) |
| `android/app/google-services.json` | (from Firebase console) | Needed by the Google Services Gradle plugin for release builds (see `docs/RELEASING.md` for the CI secret) |

## 3. Run checks

```bash
flutter analyze --no-pub
flutter test --no-pub
```

## 4. Build a release APK

Per-ABI splits (recommended for releases):

```bash
flutter build apk --release --split-per-abi --dart-define-from-file=env/dev.json
```

Outputs:

- `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`
- `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk`
- `build/app/outputs/flutter-apk/app-x86_64-release.apk`

Universal build (works on every device, larger):

```bash
flutter build apk --release --dart-define-from-file=env/dev.json
```

## 5. Signing

Release signing reads `android/key.properties` when present (see
`android/key.properties.example`). Keep the keystore and passwords outside the
repository. Verify the produced APK with:

```bash
apksigner verify --print-certs build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

## 6. Before publishing a release

1. Bump `version` in `pubspec.yaml` (and the Android `versionCode`).
2. Update `lib/core/build_info.dart` (version + stamp).
3. Run `flutter analyze --no-pub` and `flutter test --no-pub`.
4. Push a `vX.Y.Z` tag (or run the **Release Android APK** workflow
   manually). `.github/workflows/release.yml` builds and signs the split and
   universal APKs, verifies the signer, publishes the GitHub Release and
   mirrors to Codeberg when the Codeberg secrets are configured.
5. `.github/workflows/pages.yml` deploys `site/` to GitHub Pages on pushes
   touching `site/`.

Required repository secrets and manual steps are listed in
[`docs/RELEASING.md`](docs/RELEASING.md).

## License

MOVEXA is distributed under GPL-3.0. See [LICENSE](LICENSE) and
[NOTICE.md](NOTICE.md).
