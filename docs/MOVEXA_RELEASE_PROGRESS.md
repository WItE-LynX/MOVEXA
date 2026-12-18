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
- [ ] Initial commits/pushes, GitHub release, Pages enablement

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

## Manual steps left for the owner

- GitHub push uses Git Credential Manager; first push should open the browser
  sign-in. If headless, set a token with `gh auth login` or credential helper.
- Codeberg mirror needs a Codeberg account/token and repository secrets
  (`CODEBERG_TOKEN`, `CODEBERG_REPO`); workflow skips cleanly when absent.
- Enable GitHub Pages (Settings → Pages → GitHub Actions) once pushed.
- Configure repository About/topics and upload the signed APKs to the GitHub
  release created by the release workflow (or verify the automated one).
