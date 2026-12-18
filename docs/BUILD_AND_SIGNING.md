# Build and release signing

Release APKs must be signed with the MOVEXA release keystore. Debug and profile
builds keep using the debug key and are not affected by this setup.

## Why release builds were debug-signed

`android/app/build.gradle` used to do this:

```groovy
signingConfig(
    keystorePropertiesFile.exists()
        ? signingConfigs.release
        : signingConfigs.debug
)
```

When `android/key.properties` was missing, the release build silently fell back
to `signingConfigs.debug`. That is why release APKs showed `CN=Android Debug`
instead of the MOVEXA certificate.

The release build now fails with a clear message when `android/key.properties`
is missing or incomplete. The old debug fallback is available only with an
explicit opt-in:

```powershell
flutter build apk --release --android-project-arg=allowDebugSigning=true
```

`-PallowDebugSigning=true` is the shorter Gradle/Flutter form. The fallback
prints a visible warning and must never be used for a shipped APK.

## How signing works

1. Gradle reads `android/key.properties`.
2. `storeFile` is resolved relative to `android/app/` unless it is absolute.
3. Use forward slashes in `storeFile`; backslashes are escape characters in a
   Java properties file.
4. The release build uses `signingConfigs.release` only when the file contains
   `storeFile`, `storePassword`, `keyAlias` and `keyPassword`, and the store
   file exists.
5. The current release keystore is expected at
   `C:\MOVEXA_KEYS\movexa-release.jks`. The setup script also accepts the legacy
   location `C:\MOVEXA_KEYS\mkey\movexa-release.jks` if the canonical path is
   missing.
6. The current release key alias is `movexa`.

`android/key.properties` is a secret file. It is ignored by Git, together with
`*.jks`, `*.keystore`, `*.p12` and `env/dev.json`. Never commit it, paste it,
or put its passwords in a build log, screenshot or issue.

## One command

From `D:\MOVEXA\app`:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\setup_signing.ps1
```

The script is interactive. It does not need the password on the command line.

## What each prompt asks

1. **Keep existing `android/key.properties`?** Only shown if the file already
   exists. Answer `Y` to keep it and skip the password prompts. Answer `n` and
   type `REPLACE` to overwrite it with a new password.
2. **Keystore password.** Input is hidden by `Read-Host -AsSecureString`. You
   can instead paste the path of a text file whose first line is the password;
   the script reads that file locally and never prints it.
3. **Key alias.** Press Enter to use `movexa`.
4. **Key password.** Press Enter to use the same password as the store.
5. **Type `YES` to uninstall and install.** Only appears after the APK passes
   signature verification and exactly one authorised adb device is connected.
   The old debug-signed app must be uninstalled first, and its local data will
   be lost. The script never uninstalls without this confirmation.

The script then:

- validates the password with `keytool` using `-storepass:env` (the password is
  never placed on the command line),
- writes `android/key.properties` as ASCII with forward-slash paths,
- runs `flutter build apk --release --split-per-abi --dart-define-from-file=env/dev.json`,
- runs `tools\verify_signing.ps1` on `app-arm64-v8a-release.apk`,
- installs only after `PASS` and the `YES` confirmation.

The expected release certificate SHA-256 is:

```text
03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5
```

## Verified on 14 Dec 2026

The release APK built successfully, `tools\verify_signing.ps1` printed `PASS`
against the fingerprint above, the old debug-signed app was uninstalled with
owner approval, and the release APK installed and launched on `RZ8N824RNGF`
as `versionCode 2001`, `versionName 0.1.0`. The signing fix is commit
`0170241` on `master` and has not been pushed. Any later release must repeat
the verification step; a successful build alone does not prove the signer.

## Verify an APK manually

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\verify_signing.ps1 build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
```

The script finds the newest `apksigner` under
`C:\dev\Android\Sdk\build-tools`, prints only the signer certificate SHA-256,
and prints `PASS` or `FAIL`. A debug-signed APK prints a different fingerprint
and `FAIL`.

## Dry run

To check paths and tooling without typing a password, writing
`android/key.properties`, building or touching adb:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\setup_signing.ps1 -DryRun
```

A dry run never reads the keystore or `env/dev.json`; it only checks that the
paths exist.

## If the script stops

Nothing is deleted automatically. Fix the reported problem and run the same
command again.

| Message | What to do |
|---|---|
| Keystore not found | Put the existing `movexa-release.jks` at `C:\MOVEXA_KEYS\movexa-release.jks` (or the legacy `mkey` path). Do not create a new keystore if you need to update an app that was already published with the old key. |
| `env\dev.json` is missing | Create it from `env\dev.example.json`. Never commit it. |
| Password rejected by keytool | Check the password or the first line of the password file. Nothing was written. |
| `android/key.properties` incomplete | Let the script overwrite it, or add the missing keys. Use forward slashes in `storeFile`. |
| Gradle says `Release signing is not configured` | `android/key.properties` is missing or incomplete. Run the setup script, or use `-PallowDebugSigning=true` only for a throwaway build. |
| Signature verification failed | The APK was not signed by the expected key. Do not install or publish it. Check `key.properties`, the alias, and the keystore path. |
| adb says the device is unauthorised | Unlock the phone, accept the USB debugging prompt, and rerun. |
| `adb install` reports a signature mismatch | The old debug-signed app is still installed. Confirm the backup prompt and let the script uninstall it first, or uninstall `com.lynxd.movexa` manually. |
| `adb uninstall` failed | The app was not reinstalled. Fix the adb error and rerun the install step. |

## Manual build and install

If you prefer to run the steps yourself after `android/key.properties` exists:

```powershell
cd D:\MOVEXA\app
flutter build apk --release --split-per-abi --dart-define-from-file=env/dev.json
powershell -NoProfile -ExecutionPolicy Bypass -File tools\verify_signing.ps1 build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
adb uninstall com.lynxd.movexa
adb install build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
```

Uninstalling deletes the app's local data. Back it up first if you need it.

## Back up the keystore and password separately

The keystore file and its password are two separate secrets. Back them up
separately, in two secure locations. Do not store the password next to the
keystore, in this repository, in Git, in CI logs or in a screenshot.

If the keystore is lost, you cannot sign an update for an app that was
published with it. If the password is lost, the keystore cannot be used. Never
share either secret. The certificate fingerprints are public and safe to share.
