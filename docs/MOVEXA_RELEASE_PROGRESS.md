# MOVEXA public release — working notes

Living checklist for the Zangetsu-style public release work. Updated as the
implementation lands; nothing here replaces the source code or the README.

## Release model

- Public GPL-3.0 source on GitHub (`WItE-LynX/MOVEXA`) with a Codeberg mirror.
- GitHub Releases APKs with an in-app updater (GitHub latest release API, with
  a Codeberg fallback when reachable).
- No Play Store listing; sideload-first.
- Separate MIT-compatible provider repo (`WItE-LynX/movexa-providers`) carrying
  the JavaScript providers and an `index.json` manifest.
- Website deployed to GitHub Pages from `site/`.
- Existing MOVEXA features, credits and ecosystem managers stay untouched;
  MOVEXA adds its own provider host without changing CloudStream, Aniyomi,
  Mihon, LNReader, Stremio or Mangayomi flows.

## Pinned URLs

| Surface | URL |
|---|---|
| App repo | `https://github.com/WItE-LynX/MOVEXA` |
| Providers repo | `https://github.com/WItE-LynX/movexa-providers` |
| Providers manifest | `https://raw.githubusercontent.com/WItE-LynX/movexa-providers/main/index.json` |
| Latest release API | `https://api.github.com/repos/WItE-LynX/MOVEXA/releases/latest` |
| Codeberg fallback API | `https://codeberg.org/api/v1/repos/WItE-LynX/MOVEXA/releases/latest` |
| Website | `https://wite-lynx.github.io/MOVEXA/` |

## Status checklist

- [x] GPL-3.0 licence, third-party notices and licence inventory
- [x] `docs/ZANGETSU_RESEARCH.md`, README, BUILDING notes and `site/` pages
- [x] Dependencies resolved (`flutter_js`, `pointycastle`, `path_provider`,
      `url_launcher`, `xml`)
- [x] MOVEXA `sources` manifest branch in `source_network.dart`
- [x] `_movexa` ecosystem metadata enabled
- [x] Shared QuickJS bootstrap + provider wrapper (`movexa_js_bootstrap.dart`)
- [x] `MovexaHost` (single QuickJS runtime, install/load/call, fetch/crypto/
      timer/console channels, home/search/media/links mappings)
- [x] `SourceHost` routing + `homePage` delegation
- [x] Ecosystem screen copy/actions for MOVEXA providers
- [x] One-time onboarding install of the official providers repo
- [x] `WItE-LynX/movexa-providers` repo (AniKoto, HiAnime, 4K HDHub,
      VegaMovies + manifest, icons, README, MIT licence, attribution) — files
      ready at `D:\MOVEXA\movexa-providers` (separate git repo; push in item 18)
- [x] In-app updater (Dart HTTP service, Settings UI, Android install
      MethodChannel + FileProvider + `REQUEST_INSTALL_PACKAGES`)
- [x] GitHub Pages workflow, Android release workflow, Codeberg mirror notes
      (`.github/workflows/pages.yml`, `.github/workflows/release.yml`,
      `docs/RELEASING.md`)
- [x] Unit/widget tests for manifest parsing, host parsers, updater version
      logic (`test/movexa_providers_test.dart`, `test/update_service_test.dart`)
- [x] `flutter analyze --no-pub`, `flutter test --no-pub` (800 tests passing,
      analyzer clean)
- [x] Signed release APK build (`--split-per-abi`,
      `--dart-define-from-file=env/dev.json`) — arm64-v8a, armeabi-v7a and
      x86_64 outputs built; all three verified against the release certificate
      (`03:A6:…:12:E5`). Local SHA-256:
      `affc711f52f85555c8e43abd10082a2f180f6c89d7e03db61a7991d8d8f9bf71`
      (arm64-v8a),
      `17dd4da8f62a7bf44d400c86fe66f609544fa4c2cf738d44bad9745bcd364121`
      (armeabi-v7a),
      `33c98b672354b5d935659598f5077a8970137eaaaa4647ed4c28cf6fa267854a`
      (x86_64). The universal APK is produced by the release workflow.
- [x] Initial commits/pushes, GitHub release, Pages enablement — app repo
      pushed (release commit `58de906`), providers repo `117f80a`, Pages
      workflow success, release `v0.1.0` published with three APKs +
      `SHA256SUMS.txt`

## Public release v0.1.0

- Release: <https://github.com/WItE-LynX/MOVEXA/releases/tag/v0.1.0>
  (published 2026-12-18; workflow run
  [#4](https://github.com/WItE-LynX/MOVEXA/actions/runs/50317109386); annotated
  tag `v0.1.0` → commit `58de906`).
- CI assets (SHA-256 from the release `SHA256SUMS.txt`, cross-checked against
  the GitHub asset digests):
  - `MOVEXA-v0.1.0-arm64-v8a.apk` (128,144,420 bytes):
    `84407b88f1d8812e6b72ce08a6abcd5c44b908e666945cc4099612d3ecbd5271`
  - `MOVEXA-v0.1.0-armeabi-v7a.apk` (123,686,954 bytes):
    `7d35d834dba1d159f0cdfc083bf7366aa4dbf00a0e549835d88735d6638d7250`
  - `MOVEXA-v0.1.0-universal.apk` (211,575,927 bytes):
    `185e235aaf6b2e64c3b3c4d4e3a87f69ef023d5bc399609d82f48e742a257f97`
- Signing certificate: `CN=movexa`, SHA-256
  `03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5`
  (verified in CI with `apksigner`).
- Pages site: <https://wite-lynx.github.io/MOVEXA/> (workflow run #2, manual
  dispatch, success).
- Providers manifest:
  <https://raw.githubusercontent.com/WItE-LynX/movexa-providers/main/index.json>
  (commit `117f80a`).
- CI notes: the release workflow locates `sdkmanager` under
  `ANDROID_SDK_ROOT`, and verifies signatures with `apksigner` from the newest
  build-tools. Build-tools 37 prints a single signer as `V3.0 Signer:` instead
  of `Signer #1`, so the workflow matches the common
  `certificate SHA-256 digest:` suffix.

## Provider runtime notes

- Single `flutter_js` runtime (`getJavascriptRuntime(xhr:false)`), promises
  enabled with `enableHandlePromises()`, channels `fetch`, `console`,
  `crypto`, `timer`; `clearTimeout` shim installed before the shared bootstrap
  because `flutter_js` defines `setTimeout` natively but not `clearTimeout`.
- Providers are wrapped by `wrapMovexaProviderSource` so each gets a local
  `fetch`, `console`, `extractVideo` and `__SOURCE_ID`, and registers itself in
  `globalThis.__providers[sourceId]`.
- Calls use `__callProviderT(sourceId, method, argsJson, timeoutMs)` so a hung
  provider settles instead of leaving the QuickJS promise poller spinning.
- Provider files live under the app support directory at
  `movexa/providers/<sourceId>.js`.
- First-release provider set: `anikoto`, `hianime`, `fourkhdhub`, `vegamovies`.
  AniKoto, 4K HDHub and VegaMovies expose `getHome` + `getHomePage`; HiAnime
  has `getHome` and no `getHomePage`, which the host tolerates.
- `crypto` channel implements `sha256Hex` with PointyCastle `SHA256Digest` and
  `aesCtrDecrypt` with `CTRStreamCipher(AESEngine())`.

## Updater notes

- `UpdateService` uses `dart:io HttpClient` (no `dio`/`package_info_plus`).
- Checks GitHub `releases/latest` first, then Codeberg.
- Picks the APK asset matching the device ABI (arm64-v8a preferred, then
  armeabi-v7a / universal); downloads to cache, verifies size and optional
  SHA-256, then invokes the Android `com.lynxd.movexa/updater` channel.
- Installing requires `REQUEST_INSTALL_PACKAGES` and a `FileProvider` with
  authority `${applicationId}.fileprovider`.

## Remaining owner steps

- Device smoke test: install `MOVEXA-v0.1.0-arm64-v8a.apk` (or the universal
  APK), confirm the one-time provider onboarding succeeds, and run
  Settings → "Check for updates" against the published `v0.1.0` release.
- Optional Codeberg mirror: create the Codeberg repository and token, add the
  `CODEBERG_TOKEN` and `CODEBERG_REPO` repository secrets, then re-run the
  release workflow for `v0.1.0` (or wait for the next tag). The `codeberg` job
  force-pushes `main` and tags and mirrors the release assets; it is skipped
  cleanly while the secrets are absent.
- Optional repository About/topics polish on GitHub.

## Public release v0.2.0 — "Little changes" batch (2026-12-19)

- Release: <https://github.com/WItE-LynX/MOVEXA/releases/tag/v0.2.0>
  (published 2026-12-19; workflow run
  [#50444695173](https://github.com/WItE-LynX/MOVEXA/actions/runs/50444695173);
  annotated tag `v0.2.0` → commit `ce7a13b`; not a prerelease).
- CI assets (SHA-256 from the release `SHA256SUMS.txt`, cross-checked against
  the GitHub asset digests):
  - `MOVEXA-v0.2.0-arm64-v8a.apk` (128,880,394 bytes):
    `f85a509509e1041040def1442215adf28598bc729a4d801871873017a9fc8f4f`
  - `MOVEXA-v0.2.0-armeabi-v7a.apk` (124,390,160 bytes):
    `aa08150bfa480de2f3f47523c7677bb0c1a5e206c26e45bdd637e0bf26602a2c`
  - `MOVEXA-v0.2.0-universal.apk` (212,541,277 bytes):
    `6bf3088c5d18bdb7b83875926980034e9bd949b3ee359a2dda3a74b840da1e6b`
- Signing certificate: `CN=movexa`, SHA-256
  `03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5`
  (all three APKs verified in CI with `apksigner`).
- Codeberg mirror job: cleanly skipped (secrets not configured).

- Clean starting Settings root (Profile, Interface, About, and grouped
  sub-pages); no settings removed. Later-phase placeholders trimmed.
- Login/Signup/Account/Reset screens rebuilt from the reference layout with a
  working forgot-password flow and Google sign-in kept.
- About matches the reference layout: Lead Developer `WitE-LynX` with the
  GitHub avatar (`assets/branding/lead_developer.png`), Contributors empty,
  site/social links marked "Soon".
- Startup update popup (`UpdateCenter`) checks once per session, supports
  Later/Skip, beta channel and install/retry flows.
- Adult Mode switch next to Kids Mode in Edit profile (default OFF; Kids Mode
  always hides adult titles). TMDB/AniList/catalogue/notifications honour it.
- Guest mode: one local profile only; adding/managing profiles and the
  My List/Profile shell tabs require login. New guest avatar
  (`assets/branding/guest_avatar.png`).
- Companions: Lynx restored with an empty source line, Osamu Dazai re-added
  with its 30 frames, Who's Watching Ken Burns zoom eased to 1.04×.
- Example/demo titles no longer auto-seed My List or History in production;
  legacy seed ids are cleaned once and saved provider/source titles resolve
  through `TitleSnapshot`.
- Verification: `flutter analyze --no-pub` clean; `flutter test --no-pub`
  859 tests passing (includes `adult_mode_regression_test.dart`,
  `little_changes_test.dart`, `auth_screens_test.dart`,
  `update_popup_test.dart`).
- Version bumped to `0.2.0+2` (`BuildInfo` `0.2.0 (2) | 2026-12-19 |
  public-release`); `About` and `Contributors` now derive the shown version
  from `BuildInfo` instead of hardcoded strings.

## Public release v0.2.1 — bug-fix batch (2026-12-19)

- Release: <https://github.com/WItE-LynX/MOVEXA/releases/tag/v0.2.1>
  (published 2026-12-19; workflow run
  [#50477680149](https://github.com/WItE-LynX/MOVEXA/actions/runs/50477680149);
  annotated tag `v0.2.1` → commit `304df1a`; not a prerelease).
- CI assets (SHA-256 from the release `SHA256SUMS.txt`, cross-checked against
  the GitHub asset digests):
  - `MOVEXA-v0.2.1-arm64-v8a.apk` (128,880,394 bytes):
    `ffb2f602f0d5943b3b07c7895ef8bb60f84f24dc7bf4425f3a1b66b27e27f444`
  - `MOVEXA-v0.2.1-armeabi-v7a.apk` (124,390,160 bytes):
    `2b25b6465623acfe0071afb215edf4c719ddb5580b1ce74e8090b8a97c3b697c`
  - `MOVEXA-v0.2.1-universal.apk` (212,541,277 bytes):
    `99eaf927e55dded2a616bc325fe23256c5443073cadca45d0fdca2cf3ddfb08b`
- Signing certificate: `CN=movexa`, SHA-256
  `03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5`
  (all three APKs verified in CI with `apksigner`).
- Codeberg mirror job: cleanly skipped (secrets not configured).
- CI note: the first attempt failed on transient Maven Central `429 Too Many
  Requests` while resolving Gradle plugins; rerunning the failed jobs
  succeeded.

- Launch splash animation always runs to completion: backgrounding the app
  pauses the clock where it is and resuming continues the remaining sequence
  instead of skipping it.
- Guest mode drops the bundled guest avatar and restores the initials/person
  fallback across the shell, My List, Profile and Edit Profile.
- Poster language badges follow the selected language: an available selected
  non-English language shows its uppercase tag, otherwise `DUB` when English
  audio is available or `SUB` otherwise; English never shows an `ENGLISH`
  badge, and unselected/original languages never badge. Manga/Novel titles
  (CR-38) and TMDB titles (A6-D10) show no language badge.
- Companions settle on a dock-cleared baseline so spawn, wander, throw and
  drag all share the same floor and no longer slide down after launch.
- Profile dance no longer freezes: retired frames are disposed after the frame
  that still references them instead of immediately.
- Faster startup and Home: boot-path platform reads run concurrently, auth and
  low-RAM detection no longer block the first frame, TMDB home/rail/search/
  discover calls fetch genre names and movie/TV pairs in parallel, and local
  sample Home data no longer waits an artificial 500 ms.
- Sources: Mihon and Aniyomi tokens stay on their own hosts and are never
  forwarded to the CloudStream extension channel; Mihon reading-only
  `links`/`pollLinks` return an empty completed result; MOVEXA manifest rows
  without a provider URL are skipped; source add/persistence and host routing
  are covered by tests.
- Verification: `flutter analyze --no-pub` clean; `flutter test --no-pub`
  864 tests passing (includes splash pause/resume, language badges, guest
  avatar fallback, companion baseline, profile dance disposal, MOVEXA source
  add/routing flows and update popup retry). On-device smoke (install APK,
  launch animation, companion/profile dance, add and play a MOVEXA provider)
  remains pending until an Android device or emulator is attached; none is
  available in this environment.
- Version bumped to `0.2.1+3` (`BuildInfo` `0.2.1 (3) | 2026-12-19 |
  public-release`); committed as `304df1a`, annotated tag `v0.2.1` pushed.
