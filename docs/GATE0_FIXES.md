# Gate 0 — scaffold build proof

Date: 2026-11-26. Work copy: `D:\MOVEXA\app`. Scaffold code was **not modified** for Gate 0.

## Commands and results

| Step | Command | Result |
|---|---|---|
| Dependencies | `flutter pub get` | Passed; 27 packages resolved |
| Static analysis | `flutter analyze` | `No issues found!` (29.7 s) |
| Tests | `flutter test` | 4 tests passed |
| Debug APK | `flutter build apk --debug` | Passed; `build\app\outputs\flutter-apk\app-debug.apk`, 146,202,876 bytes (139.43 MiB) |

Toolchain used: Flutter 3.44.9, Dart 3.12.2, Java 17.0.21.1+2, Gradle 8.14, AGP 8.11.1,
Kotlin 2.2.20, compileSdk/targetSdk 36, minSdk 24. No version was upgraded.

## Environment issues and fixes (no source changes)

1. **First debug build auto-installed NDK 27.0.12077973.** The scaffold does not pin `ndkVersion`;
   the Flutter 3.44.9 Android template requests that NDK. Android Studio installed it and the build
   continued. This is a toolchain side effect, not a Gradle/AGP/Kotlin upgrade.
2. **The server restarted during the first build and corrupted Gradle's file-access journal.**
   The next build reported `CorruptedCacheException` for
   `C:\Users\ACER\.gradle\caches\journal-1\file-access.bin`. The APK had already been produced, but
   the command exited non-zero because PowerShell surfaced Gradle's stderr.
   Fix: `gradlew.bat --stop`, removed the disposable `C:\Users\ACER\.gradle\caches\journal-1`
   directory, reran the same plain command. Build passed in 48.9 s with exit code 0.
3. **Harmless SDK warnings.** `cmdline-tools;22.0` is intentionally installed as
   `cmdline-tools\latest`; Android tooling prints an “inconsistent location” warning and an SDK XML
   v4 warning. Licences and builds are unaffected. Do **not** upgrade `cmdline-tools\latest` to 23.0:
   that version removed `--licenses` and regresses `flutter doctor`.

## Fixes to scaffold source

None. Gate 0 passed without code, Gradle, manifest or dependency edits.

## Commit

`gate0: scaffold builds`
