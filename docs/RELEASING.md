# Releasing MOVEXA

Release automation lives in two GitHub Actions workflows:

| Workflow | File | Trigger | Result |
| --- | --- | --- | --- |
| Deploy website | `.github/workflows/pages.yml` | Push to `main`/`master` touching `site/`, or manual dispatch | Uploads `site/` and deploys to GitHub Pages (`https://wite-lynx.github.io/MOVEXA/`) |
| Release APK | `.github/workflows/release.yml` | Push a `v*` tag, or manual dispatch (optional `tag` input) | Builds and signs APKs, verifies the signer, publishes a GitHub Release, then mirrors to Codeberg if configured |

## Repository secrets

Configure these under **Settings → Secrets and variables → Actions**.
Never commit the underlying files.

| Secret | Required | What it is |
| --- | --- | --- |
| `TMDB_READ_TOKEN` | Yes | TMDB v4 read token written into `env/dev.json` |
| `OPENSUBTITLES_API_KEY` | No | OpenSubtitles key written into `env/dev.json` (empty string when absent) |
| `ANDROID_KEYSTORE_BASE64` | Yes | Base64 of the release keystore (`movexa-release.jks`) |
| `KEYSTORE_PASSWORD` | Yes | Keystore password |
| `KEY_ALIAS` | No | Key alias; defaults to `movexa` |
| `KEY_PASSWORD` | No | Key password; defaults to `KEYSTORE_PASSWORD` |
| `GOOGLE_SERVICES_JSON_BASE64` | Yes | Base64 of `android/app/google-services.json` (the Google Services Gradle plugin needs it at build time) |
| `CODEBERG_TOKEN` | No | Codeberg access token for the mirror; mirror job is skipped when absent |
| `CODEBERG_REPO` | No | Codeberg repository slug, e.g. `WItE-LynX/MOVEXA` |

Optional repository variable: `EXPECTED_SIGNING_SHA256` overrides the expected
release certificate SHA-256 (defaults to the public MOVEXA release fingerprint
in `docs/BUILD_AND_SIGNING.md`).

Create the base64 values locally without printing them, for example (use the
keystore path configured in `android/key.properties`):

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\path\to\movexa-release.jks")) | Set-Clipboard
[Convert]::ToBase64String([IO.File]::ReadAllBytes("android\app\google-services.json")) | Set-Clipboard
```

```bash
base64 -w0 /path/to/movexa-release.jks   # paste into ANDROID_KEYSTORE_BASE64
base64 -w0 android/app/google-services.json  # paste into GOOGLE_SERVICES_JSON_BASE64
```

## Release workflow steps

1. Resolve the tag/version (tag push, manual `tag` input, or `pubspec.yaml`).
2. Write `env/dev.json`, `android/key.properties`, the keystore and
   `android/app/google-services.json` from secrets.
3. Build with
   `flutter build apk --release --split-per-abi --dart-define-from-file=env/dev.json`
   and then the universal APK with `flutter build apk --release --dart-define-from-file=env/dev.json`.
4. Verify every APK signature against the expected certificate SHA-256 using
   `apksigner verify --print-certs` from the newest SDK build-tools. The
   workflow matches the common `certificate SHA-256 digest:` suffix because
   build-tools 37 labels a single signer as `V3.0 Signer:` instead of
   `Signer #1` (build-tools 36 and older).
5. Rename outputs to `MOVEXA-vX.Y.Z-arm64-v8a.apk`,
   `MOVEXA-vX.Y.Z-armeabi-v7a.apk` and `MOVEXA-vX.Y.Z-universal.apk`, and
   write `SHA256SUMS.txt`.
6. Publish the GitHub Release with generated notes and those four files.
   The in-app updater reads the GitHub `releases/latest` API and picks the APK
   for the device ABI.

Latest public release is
[`v0.2.1`](https://github.com/WItE-LynX/MOVEXA/releases/tag/v0.2.1)
(2026-12-19); the first release was
[`v0.1.0`](https://github.com/WItE-LynX/MOVEXA/releases/tag/v0.1.0)
(2026-12-18). Asset checksums and signer details are recorded in
`docs/MOVEXA_RELEASE_PROGRESS.md`.

## Codeberg mirror

The `codeberg` job runs after the GitHub Release and is **skipped cleanly**
unless both `CODEBERG_TOKEN` and `CODEBERG_REPO` are set. When enabled it:

- force-pushes `main` and all tags to `https://codeberg.org/<CODEBERG_REPO>`;
- creates (or reuses) the Codeberg release for the same tag;
- uploads the three APKs and `SHA256SUMS.txt` as release assets.

The in-app updater tries GitHub first and falls back to
`https://codeberg.org/api/v1/repos/WItE-LynX/MOVEXA/releases/latest`.

Manual prerequisites outside CI:

- Enable GitHub Pages: **Settings → Pages → Source: GitHub Actions**.
- Create the empty Codeberg repository and token with repository write access.
- If the app repository is on `master` locally, rename/push it as `main` (or
  keep both; both branches trigger Pages).

## Providers repository

`WItE-LynX/movexa-providers` is a separate MIT-licensed repository with
`index.json`, `providers/*.js`, `icons/*.png`, `README.md`, `LICENSE` and
`ATTRIBUTION.md`. The app's one-time onboarding fetches
`https://raw.githubusercontent.com/WItE-LynX/movexa-providers/main/index.json`.
Whenever a provider script changes, update its `sha256` in `index.json`:

```powershell
Get-FileHash -Algorithm SHA256 providers\anikoto.js
```

The first release ships `anikoto`, `hianime`, `fourkhdhub` and `vegamovies`.
