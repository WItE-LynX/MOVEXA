# MOVEXA — source / streaming session backup

**Backup created:** 7 December 2026, end of the repository-import session.
**Project:** `D:\MOVEXA\app` (Flutter, Android, `com.lynxd.movexa`).
**Checkpoint commit:** `e5229f7 feat: add CloudStream extension host, playback and downloads`
(local only, **not pushed**). The whole repo is also bundled at
`D:\MOVEXA\backups\movexa_app_20261207.bundle` (71.7 MB, predates this commit).
**Phone:** `RZ8N824RNGF` (Samsung SM-A217F) was disconnected at resume time; reconnect
USB before ADB work.
**Batch B:** not started. Do not start it in the next session.

**Live status:** this file is updated at every work checkpoint. Check the “Live
worklog” section at the bottom for the latest state. The checkpoint commit above is
the last known-good backup; later edits may be uncommitted until the next checkpoint.

**Latest checkpoint (8 Dec 2026):** CloudStream extension host, playback ladder,
HLS/AES downloads, player controls, metadata separation and title source routing are
committed; `flutter analyze` clean, **547 tests passed**, fresh profile APK built —
on-device verification still pending. See Section 10.

> This file is the resume point. Read it first, then
> `docs/SOURCE_SETTINGS_STATE.md` and `docs/SESSION_HANDOFF.md`.

---

## 1. What is complete in this session

### 1.1 Real repository metadata import (working, device-verified)

The owner supplied this CloudStream repository:

```
https://raw.githubusercontent.com/phisher98/cloudstream-extensions-phisher/refs/heads/builds/repo.json
```

It was fetched on the phone. `repo.json` (343 B) names the repo **Phisher Repo**
and points at a `plugins.json` containing **93 source entries** (earlier notes said
19; the live file is 93). The source list loaded, icons loaded, and sources could
be installed.

Implemented:

- `lib/features/sources/source_network.dart` — new file.
  - `RemoteSourceDraft`, `RemoteRepoDraft`, `RemoteRepoException`.
  - `typedef RemoteRepoLoader`.
  - `SourceRepoFetcher.loader` is swappable so widget tests never touch the network.
  - `fetchRemoteRepo(url)` uses `dart:io HttpClient` (no new pub dependency).
  - Parses CloudStream `repo.json` → `pluginLists[]` → plugin arrays.
  - Also handles a bare plugin array, inline `plugins`, and Stremio manifest shape.
  - Filters `status == 0`; maps name/language/version/tvTypes/description/icon/url host.
  - 15 s connect timeout, 20 s read timeout, 8 MB cap, friendly errors.
- `lib/features/sources/source_library.dart`
  - `_writeCustomRepos` now serialises each repo's `sources` array.
  - `_customRepoFromJson` restores real sources; preview sources only if the saved
    array is empty (legacy repos).
  - `addRemoteRepo(ecosystemId, url, kind, draft)` stores fetched source metadata.
  - `addCustomRepo` remains the legacy/preview fallback.
- `lib/features/sources/source_models.dart`
  - `SourceEntry` gained `iconUrl` (serialised by the library).
  - Repo dialog copy updated for CloudStream / Aniyomi / Mihon / LNReader / MOVEXA.
- `lib/features/sources/ecosystem_sources_screen.dart`
  - Add-repo is now async: duplicate-URL check, blocking "Fetching repository
    sources…" dialog, success toast `"<repo> added · N sources"`, friendly error
    dialog, nothing stored on failure.
  - Installed row subtitle now uses the repo name + version instead of the raw
    `custom-<timestamp>` id; source subtitle is allowed 2 lines.
  - Source avatars render `iconUrl` through `Image.network` (letter fallback).
  - No-fetch copy removed.
- `lib/core/ui/settings_widgets.dart` + `source_settings_screen.dart`
  - `SettingsTile` gained `scaleTitleDown`; trailing-switch rows use a `FittedBox`
    so "Auto-update extensions" no longer truncates at `font_scale=1.1`.
- `lib/features/sources/source_widgets.dart`
  - `SourceAvatar` gained `iconUrl` + clipped remote image.
  - Source preferences subtitle replaced raw repo id with repo name (last edit,
    **made after the installed APK was built** — rebuild needed).
- `test/source_settings_test.dart`
  - Fake network-free `RemoteRepoLoader` in `setUp`/`tearDown`.
  - New tests: fetch error stores nothing; CloudStream parser; Stremio parser.
  - **507 tests passed**; analyzer was clean before the final prefs-subtitle edit.

### 1.2 Verification actually done

| Gate | Result |
|---|---|
| `flutter analyze --no-pub` | 0 issues (before the final prefs-subtitle edit) |
| `flutter test --no-pub` | **507 passed** |
| Profile APK | 188,745,213 B, SHA-256 `5D4DACDD66E22AAC509FD24CEAAA96C299981CDE480A80C29F2020E28A08E4B6`, built 7 Dec 2026 16:08 |
| Install | `adb install -r -d` success on `RZ8N824RNGF` |
| Repo add | Phisher Repo loaded, 93 sources, 2 installed, icons + versions correct |

Device observations:

- CloudStream → Repositories → Phisher Repo: **93 sources**, `Phisher98`.
- Installed: **AnimePahe v64**, **AniVortex v18** (installed while testing; subtitle
  correctly showed `Phisher Repo · vNN`).
- Source icons load from remote `iconUrl` (AnimePahe santa, Animexin lotus, etc.).
- Source preferences opened; language/quality/adult controls work.
- Old `raw.githubusercontent.com` preview repo was removed before the real add.
- `Mangayomi` still has the old `example.com` repo (0 installed sources).
- Source settings (S25) was reached through the Providers hub; the auto-update title
  fix is in the installed APK. The Sources-tab gear shortcut was verified earlier.
- Phone font scale is `1.1`.

### 1.3 Captures

Pulled to `D:\MOVEXA\visual_ref\verify\source_settings\s33…s51*.png`
(`visual_ref/` is gitignored). The matching files under `/sdcard/MOVEXA_TEST/`
were deleted from the phone after pulling. Do not commit `visual_ref/`.

---

## 2. Working tree at backup time

Modified (uncommitted before the backup commit):

```
docs/BATCH_A2_DECISIONS.md
docs/SESSION_HANDOFF.md
docs/SOURCE_SETTINGS_STATE.md
lib/core/ui/settings_widgets.dart
lib/features/sources/ecosystem_sources_screen.dart
lib/features/sources/source_library.dart
lib/features/sources/source_models.dart
lib/features/sources/source_settings_screen.dart
lib/features/sources/source_widgets.dart
test/source_settings_test.dart
```

New:

```
lib/features/sources/source_network.dart
docs/SESSION_BACKUP_SOURCE_STREAMING.md
```

The backup commit is local only. Verify with `git log -1 --oneline` in
`D:\MOVEXA\app`; do **not** push.

---

## 3. New owner requirements (this is the next work)

The owner answered after seeing the working repo import:

1. **Streaming and download must actually work from added repos.**
   - Their words: repos load scraper plugins; plugins act like a mini-browser and
     extract direct HLS/MP4 links from public sites; the app plays them in the
     built-in player or sends them to the download manager; DNS-over-HTTPS is used
     to bypass ISP blocks. “esha hi karna hai” (do it exactly like this).
   - This means the next session must build the plugin runtime / playback /
     download path, not just metadata.
2. **Metadata must be a separate setting from the repo list.**
   - “movexa provider me abhi empty rkho” — keep the MOVEXA ecosystem empty for now.
   - “metadata ka alg settings banao” — create a dedicated metadata settings surface.
   - “health screen se bhi metadata hatao” — remove TMDB/AniList metadata from
     Source health.

Neither requirement is implemented yet. Nothing below the metadata import has been
started.

---

## 4. Streaming research — read before coding

### 4.1 What a CloudStream repo actually contains

`repo.json` → `pluginLists[]` → `plugins.json` entries contain extension metadata
and a `url` to a **`.cs3` binary**. There is no stream URL in the manifest. The
`.cs3` file is a DEX/JAR containing Kotlin scraper code. To resolve a stream, the
app must download the `.cs3`, load it with a class loader, and execute its
`MainAPI` code. This is exactly what CloudStream does.

### 4.2 Hard constraints discovered

- **Licensing:** CloudStream and its `library` module are **GPL-3.0**. Linking the
  library into MOVEXA would make MOVEXA a GPL derivative and require publishing
  corresponding source under GPL-3.0. Do not silently add this dependency.
  Get an explicit owner decision on making MOVEXA GPL-3.0-compatible.
- **Security:** `.cs3` code runs in-process and has app-level access. A malicious
  repo/extension can read app data or make arbitrary requests. The earlier
  "no remote code execution" rule is incompatible with this feature. The owner
  has been warned and asked for it; still gate it behind an explicit in-app warning
  and a per-repo trust prompt.
- **Android only:** the runtime needs `DexClassLoader`/`PathClassLoader` and the
  CloudStream plugin API. This is a native Kotlin bridge, not pure Dart.
- **API surface:** plugins call `com.lagradost.cloudstream3.*` (`MainAPI`, `app`,
  `SubtitleHelper`, extractors, `APIHolder` registration, etc.). A minimal host is
  not enough; the API version must match the extensions.
- **JitPack:** the library is published to JitPack for extension authors. The
  host still needs plugin loading, provider registration, coroutine/network
  plumbing, and a player/download manager.
- **Rules:** CloudStream's `PluginManager` depends on the full app (`MainActivity`,
  `R`, notifications), so it cannot be copied wholesale. A clean host is required.

### 4.3 Viable paths (pick one in the next session)

| Path | What works | Cost / risk |
|---|---|---|
| A. CloudStream `.cs3` host | Real streams for Phisher Repo and similar | GPL-3.0, remote code, native Kotlin, multi-day spike |
| B. Stremio addon protocol | Real HLS/MP4 streams from addons that return direct URLs; safe, no code execution | Does not run CloudStream `.cs3` providers |
| C. Mangayomi JS extensions | Real streams for Mangayomi repos; JS engine + API compatibility | Different repo format; not the supplied CloudStream repo |
| D. Metadata + direct URL only | Safe foundation, no arbitrary scraper | Will not satisfy “any repo” |

**Recommended sequence if the owner approves GPL + remote code:**

1. Player foundation: a source-agnostic playback screen that accepts an HLS/MP4
   URL, plus a download manager (progress, cancel, save location, notification).
2. Resolver interface + fixture: `StreamResolver.resolve(source, title)` returns
   `StreamLink(uri, quality, headers, subtitles)`.
3. CloudStream host spike in `android/app/src/main/kotlin/...`:
   `PathClassLoader` → manifest → `BasePlugin`/`Plugin.load()` → capture
   `MainAPI` providers → expose `search/load` through a MethodChannel.
4. Download one small known extension and test one provider end-to-end.
5. Only then wire the 93-source UI and add the trust/security prompt.

Do not claim streaming works until a real play + download test succeeds on the
phone.

---

## 5. Metadata separation — implementation plan (not started)

1. `source_models.dart`
   - Remove the built-in TMDB/AniList entries from `_movexaRepo` (or remove the
     repo and set `_movexa.repos = []`). Keep the MOVEXA ecosystem row, empty.
   - Delete `kSourceHealthSeed` TMDB/AniList entries.
   - Set MOVEXA `active: false` until it has sources.
2. New `lib/features/settings/metadata_settings_screen.dart`
   - Separate page/sheet: **Movie & TV metadata** (TMDB when configured, SAMPLE
     fallback) and **Anime metadata** (AniList when configured, SAMPLE fallback).
   - Show real status only; Simkl/MyAnimeList stay “not configured / tracker only”.
   - Reuse existing `onlineMetadata`, metadata language and region settings.
   - Do not present fake provider switching if the implementation cannot honour it.
3. `settings_screen.dart`
   - Add a **Metadata** row under “Services & trackers” (or its own section) that
     opens the new page. Keep Sources and Metadata visually separate.
4. S25 (`source_settings_screen.dart`)
   - Remove any metadata wording from the Providers/source copy.
   - Optionally add a separate Metadata link row; do not list metadata under
     Providers.
5. Source health (`source_health_screen.dart`, `source_library.dart`)
   - With MOVEXA empty, health naturally has no TMDB/AniList rows. Remove the
     `kSourceHealthSeed` dependency and the `movexa` fallback id if it is no longer
     meaningful.
6. Tests/docs
   - Providers hub starts at `0 sources ready`; update the current tests that
     expect `2 sources ready`, TMDB/AniList in priority/health, and `movexa-*`
     preference ids.
   - Add a metadata-settings widget test.
   - Update `SOURCE_SETTINGS_STATE.md`, `SESSION_HANDOFF.md`,
     `BATCH_A2_DECISIONS.md`.

---

## 6. Next-session checklist (in order)

1. Read this file; run `git status` and `git log -1` in `D:\MOVEXA\app`.
2. Reconnect `RZ8N824RNGF`; confirm `adb devices -l`.
3. Run `flutter analyze --no-pub` and `flutter test --no-pub` after the final
   `source_widgets.dart` edit (it was not re-run).
4. Decide the streaming path (Section 4.3). Get explicit GPL/security approval if
   choosing CloudStream `.cs3`.
5. Implement metadata separation (Section 5) and update tests.
6. Build/install a fresh profile APK, verify:
   - MOVEXA provider is empty; metadata only in Settings.
   - Source Health shows no TMDB/AniList.
   - Existing Phisher Repo still loads and installs.
7. If approved, build the player/download foundation and the `.cs3` host spike.
8. Test playback and download on the phone with a real source; record evidence.
9. Clean `/sdcard/MOVEXA_TEST/`, keep captures only under `visual_ref/`.
10. Commit locally; **do not push**. Do not start Batch B.

---

## 7. Commands and constraints

```
cd D:\MOVEXA\app
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --profile --dart-define-from-file=env/dev.json
adb -s RZ8N824RNGF install -r -d build\app\outputs\flutter-apk\app-profile.apk
```

- Never read or print `env/dev.json`; pass it only through
  `--dart-define-from-file=env/dev.json`.
- Do not reset/clean/checkout or discard user work.
- Do not touch `C:\MOVEXA_KEYS`, kit or `user_assets`.
- Capture only under `/sdcard/MOVEXA_TEST/`, pull to `visual_ref/verify/`, then
  delete from the phone. `visual_ref/` stays out of git.
- Do not push commits. Do not start Batch B.
- Tests must use `--no-pub`; the analyzer must use `--no-pub`.
- Phone font scale is `1.1`; check long titles at that scale.

## 8. Known issues / follow-ups

- Final `source_widgets.dart` prefs-subtitle edit is **not** in the installed APK
  and was not re-analyzed.
- `SourceAvatar` now loads remote icons via `Image.network`; this bypasses the
  metadata image allowlist and needs a privacy/security review.
- Duplicate repo check compares the exact trimmed URL only (no trailing-slash
  normalisation).
- Stremio Addons remains preview-only; its copy still says so.
- Old `example.com` repo remains in Mangayomi on the phone (0 installed sources).
- CloudStream repo on the phone has 2 installed sources from testing; keep or
  uninstall as needed.
- `source_network.dart` uses `dart:io HttpClient`, so web builds would need a
  separate transport.
- CloudStream `.cs3` loading/playback is implemented in the working tree but
  **not yet device-verified**. Do not tell the owner streaming works until a
  real AnimePahe play + download passes.

## 9. Copy-paste prompt for the next session

> Continue the MOVEXA source/streaming work from
> `D:\MOVEXA\app\docs\SESSION_BACKUP_SOURCE_STREAMING.md`. Read that file first,
> then `docs/SOURCE_SETTINGS_STATE.md`. The repo import works and was verified on
> `RZ8N824RNGF` (Phisher Repo, 93 sources, AnimePahe/AniVortex installed). Next:
> (1) keep the MOVEXA provider empty and move metadata to a separate Settings
> surface, removing TMDB/AniList from Source health; (2) implement real
> streaming/download from added repos. The owner explicitly wants CloudStream-style
> scraper plugins, but the `.cs3` runtime is GPL-3.0 and executes remote code, so
> confirm licensing/security before adding it, then build the player/download
> foundation and a plugin-host spike. Do not push, do not start Batch B, never
> print `env/dev.json`.

---

## 10. Live worklog

### 7 Dec 2026 — metadata separation done, CloudStream host spike started

**Backup doc path:** `D:\MOVEXA\app\docs\SESSION_BACKUP_SOURCE_STREAMING.md`
(inside `D:\MOVEXA`; tracked by git).

**Metadata separation (complete, uncommitted):**

- New `lib/features/settings/metadata_settings_screen.dart` with separate
  Movie & TV (TMDB) and Anime/Manga/Novel (AniList/MAL) surfaces; online-metadata
  switch, language and region rows. It never mounts a repository source.
- `lib/features/sources/source_models.dart`: MOVEXA ecosystem kept but now
  `repos: []`, `active: false`; built-in TMDB/AniList entries and
  `kSourceHealthSeed` removed.
- `lib/features/sources/source_library.dart`: health no longer seeds metadata.
- `Settings` now lists **Metadata** above **Sources**; stale copy in S15/S25
  updated. Source health lists only installable repo sources.
- `test/source_settings_test.dart`: updated expectations for `0 sources ready`,
  empty MOVEXA and real repo sources; metadata-separation tests added.
- `flutter analyze --no-pub`: clean. `flutter test --no-pub`: **509 passed**.
- These edits are **not committed** and the installed APK predates them.

**CloudStream `.cs3` host spike (in progress, uncommitted):**

- Confirmed `com.github.recloudstream.cloudstream:library-jvm:master-SNAPSHOT`
  is on JitPack and contains `APIHolder`, `BasePlugin`, `MainAPI`,
  `ExtractorLink`, `app` (`MainActivityKt`) and extractors.
- Kotlin bumped to `2.4.0` in `android/settings.gradle` because the library is
  compiled with Kotlin 2.4 metadata.
- Added JitPack to `android/build.gradle` and the `library-jvm` dependency to
  `android/app/build.gradle`.
- Added a binary-compatible `com.lagradost.cloudstream3.plugins.Plugin` shim at
  `android/app/src/main/kotlin/com/lagradost/cloudstream3/plugins/Plugin.kt`
  with `load(context)`, `resources` and `openSettings`.
- Added `android/app/src/main/kotlin/com/lynxd/movexa/extensions/CloudStreamHost.kt`
  as a placeholder that proves the API classes resolve.
- Kotlin 2.4 incremental caches fail on this Windows checkout
  (`Could not close incremental caches`); `kotlin.incremental=false` was added to
  `android/gradle.properties`. Native compile retry is in progress.
- Decompiled `AnimePahe.cs3`: manifest is
  `{pluginClassName: com.phisher98.AnimePaheProviderPlugin, name: AnimePahe,
  version: 64, requiresResources: false}` and the class extends
  `com.lagradost.cloudstream3.plugins.Plugin`.
- AnimePahe also references app-only classes `CloudStreamApp`
  (`getContext`, `setKey`) and `CommonActivity` (`getActivity`, `showToast`);
  minimal shims are required before it will run.
- **Implemented and compiled (uncommitted):**
  - `CloudStreamHost`: download + optional SHA-256 check, `PathClassLoader`,
    manifest read, `Plugin.load(context)`, provider registration,
    `search` / `load` / `loadLinks`, uninstall and cleanup.
  - App-class shims: `CloudStreamApp`, `CommonActivity`, `utils/DataStore`.
  - `MainActivity`: `com.lynxd.movexa/extensions` MethodChannel with
    install/load/providers/search/loadMedia/links/uninstall.
  - Dart bridge `lib/features/sources/extension_host.dart`.
  - `SourceBrowseScreen`: extension search → episodes → links → Play/Download.
  - `LocalVideoPlayerScreen`: network HLS/MP4 + headers + extension subtitles.
  - Real downloader (`lib/features/downloads/download_service.dart`) and a
    Downloads screen backed by it.
  - Repo metadata now carries `pluginUrl`, `fileHash` and `internalName`, with
    lazy re-fetch for repositories added by older builds.
  - CloudStream's `app`/`insecureApp` OkHttp clients are switched to
    `DnsOverHttps` (`https://1.1.1.1/dns-query`) so provider scraping bypasses a
    blocked ISP resolver.
  - Packaging excludes duplicate `META-INF/.../OSGI-INF/MANIFEST.MF`; R8 keep
    rules preserve `com.lagradost.**`, the host and the shims; the network
    security config permits cleartext for third-party HTTP media only.
- **First device run (8 Dec 2026, build 00:44):** opening the installed
  AniVortex source failed with
  `No field $stable of type I in class ...plugins.Plugin`. Extensions compiled
  with the Compose compiler read `Plugin.$stable` in their class initializer;
  the shim now declares `@JvmField val `$stable`: Int = 0` (verified with
  `javap` as `public static final int $stable`).
- Also fixed before that run: `ExtensionHost.supported` was inverted
  (`!Platform.isAndroid`), so Android skipped every real `.cs3` install; it is
  now `Platform.isAndroid`. Native `uninstall` now deletes an on-disk `.cs3`
  even if the plugin is not loaded in memory.
- **Verification done:** `:app:compileDebugKotlin` and `:app:compileProfileKotlin`
  succeed; `flutter analyze --no-pub` clean; `flutter test --no-pub` = **509
  passed**.
- **Profile APK (built 8 Dec 2026 00:44):**
  `build\app\outputs\flutter-apk\app-profile.apk`, 193,532,172 B (184.6 MB),
  SHA-256 `0D5AA2C678389FF6BB12190859D02826718812E5447C417C212906EA42302AC5`.
  Dex check confirms `CloudStreamHost`, `Plugin`, `CloudStreamApp`,
  `CommonActivity`, `DataStore` and `APIHolder` are packaged; the manifest
  permits cleartext for third-party HTTP media.
- **Verification pending:** device install on `RZ8N824RNGF` (ADB currently shows
  no device), real AnimePahe search/play/download, DoH log check, Downloads
  screen.
- **GPL-3.0:** `library-jvm` is GPL-3.0. This spike is local and uncommitted;
  do not distribute a build with it until the owner confirms MOVEXA's
  GPL-3.0 compliance plan. Do not claim streaming works until a real play +
  download passes on the phone.

### 8 Dec 2026 — Zangetsu 2.3.6 parity: real link sessions, CF solver, HLS filter, encrypted downloads

**Reference:** Zangetsu 2.3.6 APK was decoded and its source cloned to
`D:\MOVEXA\zangetsu_src` (commit `8c93e46`, MPL-2.0, reference only — outside
the app repo). The native `.cs3` host, Cloudflare handling, HLS normalization
and download flow were studied and re-implemented for MOVEXA.

**Native host (uncommitted):**

- Added `com.lagradost.cloudstream3.utils.DataStore` with the Jackson
  `mapper` + `getSharedPrefs(Context)` surface old (inlined) plugins need, plus
  the newer `Context.getKey/setKey/removeKey/containsKey/getKeys` extensions.
- `CloudStreamApp` now delegates settings through `DataStore` (JSON), so reads
  and writes round-trip with plugin bytecode.
- Added app-class shims: `Event`/`EmptyEvent`, `AcraApplication`,
  `MainActivity` lifecycle events, `DataStoreHelper`, `HomeViewModel` and
  `PluginManager`/`PluginData`.
- Added binary-compatible `com.lagradost.cloudstream3.network.CloudflareKiller`
  with `getCookieHeaders`; its WebView solver is active in MOVEXA (Zangetsu's
  own solver is currently disabled) and is suppressed during provider search
  via `CfClearance.searchDepth`. The shared client also wires the WebView
  cookie jar and the `cf_clearance` UA interceptor.
- `CloudStreamHost.load()` now fires `mainPluginsLoadedEvent`,
  `afterPluginsLoadedEvent` and `afterRepositoryLoadedEvent` after each plugin
  load (MOVEXA loads one extension at a time) and de-duplicates providers the
  callbacks re-register.
- Link resolution moved to sessions ported from Zangetsu:
  `links(fast=true)` returns on the first link plus a short grace window, the
  resolve keeps running in the background, `pollLinks` reads the growing set,
  and `cancelLinks` stops it. Sessions cap at 60 s and reuse a running resolve
  for 30 s.
- Added `CloudStreamHlsFilter`: captures masters fetched by plugins, collapses
  variant links back to the master when they belong to it, restores a master
  when a variant has external audio, and probes uncached candidates once. This
  keeps demuxed-audio HLS streams playable.

**Dart/UI:**

- `ExtensionHost` gained `links(fast:)`, `pollLinks` and `cancelLinks`;
  `ExtensionLinks` carries a `done` flag plus per-link DASH/DRM fields.
- `SourceBrowseScreen` opens the links sheet as soon as the first link lands
  and polls every 700 ms while the native resolve keeps gathering mirrors;
  closing the sheet cancels the resolve. The sheet shows a live "Looking for
  more sources…" row until the resolve finishes.

**Downloads (`lib/features/downloads/download_service.dart`):**

- HLS master playlists are followed up to 3 levels and the variant closest to
  the requested quality is chosen (highest bandwidth when unknown).
- AES-128-CBC segments are decrypted with PKCS7 unpadding, including rotated
  keys (per-segment `EXT-X-KEY` state) and explicit/media-sequence IVs.
- fMP4 downloads keep the `EXT-X-MAP` init segment, are saved as `.mp4`, and
  MPEG-TS downloads save as `.ts` with decoy-prefix stripping.
- Segment/key fetches retry transient failures (3 attempts, no 4xx retries);
  cancellation still deletes the partial file.
- Added `pointycastle: ^3.9.1` (used only for AES-CBC). `flutter pub get` ran.

**Verification this session:**

- `flutter analyze --no-pub`: clean.
- `flutter test --no-pub`: **518 passed** (9 new HLS crypto/IV/TS-sync tests in
  `test/hls_download_test.dart`).
- `:app:compileProfileKotlin`: BUILD SUCCESSFUL.
- Phone `RZ8N824RNGF` is connected again (`adb devices -l` shows it).
- Profile APK rebuild is running; install + real AnimePahe play/download is
  still **pending**. Do not claim streaming works until that passes.
- GPL-3.0 distribution warning is unchanged.

### 8 Dec 2026 — first on-device runs (progress + remaining blocker)

**Build/install (15:08 and 15:20 builds):**

- New profile APK: `build\app\outputs\flutter-apk\app-profile.apk`,
  193,779,756 B, SHA-256
  `64541AFCAFF64D28CA759DA879CE1F6E22891C85E846865B39C1640DBAB2D086`.
  Installed with `adb install -r -d`; app launches with no fatal error.
- First launch crashed with `IllegalStateException: You need to use a
  Theme.AppCompat theme ... with this activity`; `MainActivity` is an
  `AppCompatActivity`. Fixed by switching `LaunchTheme`/`NormalTheme` in
  `values-night/styles.xml`, `values-v31/styles.xml` and
  `values-night-v31/styles.xml` to `Theme.AppCompat.NoActionBar` (the default
  `values/styles.xml` already used it). Rebuilt and verified launch.
- Opening the CloudStream provider → AnimePahe → source browse screen crashed
  the process with:
  `IllegalStateException: network interceptor CloudflareKiller must call
  proceed() exactly once`. The killer retries after solving a challenge, so it
  cannot be a **network** interceptor. `CloudStreamNetwork` now adds it with
  `addInterceptor(...)` (application chain); rebuilt, installed and verified:
  no crash, browse/search screen opens.
- Confirmed installed extensions load: `Loaded AnimePahe with 1 provider(s)`
  and `Loaded AniVortex` logs. The CloudStream screen lists both (Phisher Repo,
  2 installed) and the Native install path works.

**Remaining blocker — AnimePahe search:**

- Search `Naruto` returns no results. Logcat shows AnimePahe's own CF flow:
  `CfWebFetch: opening hidden browser page https://animepahe.pw/`,
  `the browser itself is being challenged (needs a click)`,
  `CF challenge persists on .../api?m=search... – showing WebView dialog`,
  `CfWebViewDialog: AnimePahe: loading .../api?m=search...`, then
  `IOException: Canceled` from `com.phisher98.CFBypassInterceptor`.
- The plugin's `CfWebViewDialog` (a Material `BottomSheetDialogFragment`) is
  added through the activity's support FragmentManager, but it never becomes
  visible on screen; the search times out / is cancelled with no results.
  Chromium console shows Turnstile `postMessage` origin errors from
  `challenges.cloudflare.com`, i.e. the challenge is interactive.
- Not yet diagnosed: whether the fragment fails to show because of the app
  theme (Material attributes), because it is added off the main thread, or
  because AnimePahe's shared CF code dismisses itself. Next step is to log the
  `runCatching` failure around `commitAllowingStateLoss` (the plugin hides it
  behind `com.lagradost.api.Log.e`) and try the MaterialComponents theme on
  `MainActivity` if the dialog still does not render.
- Device `RZ8N824RNGF` disconnected again at ~16:25 while retrying the
  AniVortex source; install/launch state above is preserved, but no play or
  download has been verified. Do **not** claim streaming works.

### 8 Dec 2026 — Auto Resolve on open + smart language ranking (uncommitted)

**Auto Resolve on open:**

- New `lib/features/sources/source_auto_resolve.dart` and
  `auto_resolve_card.dart`. Opening a title waits for metadata, then sweeps
  installed streaming sources for an exact normalized-title match with a
  non-empty episode list (max 3 queries per source). Leaving the screen
  cancels the sweep; successes are cached and re-validated on the next open.
- `SourceLibrary.autoResolveOnOpen` + Settings → Sources switch
  (`source-settings-auto-resolve`), registry entry
  `sources.autoResolveOnOpen`.
- `TitleDetailScreen` routes Play/Resume/episode/movie TMDB playback through
  the matched source, with local-file fallback when no source matches.

**Smart language ranking:**

- New `lib/features/sources/source_capabilities.dart`: per-source observed
  audio languages, subtitle languages and sub/dub episode counts, stored as
  JSON in SharedPreferences (`sources.capability.<id>`). ISO codes fold to
  names; voices/subtitles are deduplicated.
- Score: 4 × audio languages + 3 × subtitle languages + 2 if dubs exist + 1
  if subs exist. Ties keep the manual order; unmeasured sources are not
  invented.
- `SourceLibrary.rankedSources`/`resolveSources` + `sources.smartPriority`
  (default on) + Settings → Sources switch and the Source Priority screen
  (top source gets a **Best languages** badge, each row shows its observed
  counts, manual drag only when smart priority is off).
- Auto Resolve's candidate list now uses `resolveSources`, so the richest
  installed source is tried and selected first. A cached match from a
  lower-ranked source no longer bypasses a richer one.
- `CloudStreamHost.loadMedia` now reports `subCount`/`dubCount` from
  `DubStatus` groups; `ExtensionMedia` parses them. Capabilities are recorded
  by Auto Resolve, `SourceBrowseScreen` and detail playback.
- New `test/source_capability_test.dart` (serialization/merge, language
  folding, score ordering, smart on/off, cached-match bypass, detail card).
  `test/source_settings_test.dart` updated for the smart switch.
- `flutter analyze --no-pub` clean; targeted tests pass. Full suite and
  profile APK rebuild running; device verification still blocked until ADB
  sees `RZ8N824RNGF`.

### 8 Dec 2026 — Advanced player controls and look (uncommitted)

- New `lib/features/player/player_controls_config.dart`: a stable control
  registry (speed, tracks, quality, sources, more, rotate, fit, info, sleep,
  next) plus a `PlayerControlsConfig` saved as JSON in
  `player.controlsTop/Left/Right`. `sanitised()` drops unknown/duplicate ids,
  caps the top bar at five, and forces the pinned More button back onto a bar.
- `PlayerControlsScreen` (S46) is now a real arrangement editor: live preview,
  slot cards with drag reorder, a Move menu, pinned/always-on rows, subtitle
  fallback, reset, and the `settings-page-Player controls` key kept. Defaults
  are top `info`; left `speed, tracks, quality, sources, more`; right
  `rotate, fit` — the Zangetsu shape, minus controls this engine cannot honor.
- `LocalVideoPlayerScreen` renders the top bar and both bottom clusters from
  that config with Zangetsu-style pill chips. Hidden controls are listed in
  the More sheet and remain actionable; Next only appears when a next episode
  exists. Fixed play/pause, seek bar, MegaSkip, back and lock stay put.
- New advanced settings wired end to end:
  - `player.seekbarStyle` Normal/Wavy, with a clean-room three-ribbon
    `WavySeekBar` painter (`lib/features/player/wavy_seekbar.dart`);
  - `player.seekButtons` hides the 10-second transport buttons;
  - `player.nextEpisodePopup` + `player.nextEpisodeCountdown` (3–30 s,
    default 6) show an Up Next card with Cancel / Play now before autoplay;
  - `player.info.source/format/speed/sleep` choose the info-overlay lines.
- Tests: new `test/player_controls_test.dart` (defaults, sanitising, moves,
  reorder, save/load + corrupt fallback, editor widget, new prefs) and
  `test/wavy_seekbar_test.dart` (tap seek, empty/full paint). Settings and
  registry tests updated for the living-room editor.
- Docs: `docs/ZANGETSU_RESEARCH.md` §4 records the arrangement editor, wavy
  bar, Up Next card and selectable overlay fields.
- Verification: `flutter analyze --no-pub` clean; targeted tests pass. Full
  suite + profile APK rebuild + on-device `RZ8N824RNGF` check in progress.

### 8 Dec 2026 — Title Play no longer falls back to a local file (uncommitted)

- Root cause: with no installed source (or before the sweep matched), Play,
  episode rows and the TMDB movie card built `LocalVideoPlayerScreen` with no
  media; its `initState` immediately opened the Android video picker. Pressing
  Play on a metadata title therefore showed “Play a local video”.
- `TitleDetailScreen` now resolves Play and episode taps from installed
  sources. An explicit Play may search even when the on-open sweep is off, and
  a match auto-opens the requested episode. No match shows a retry dialog; no
  installed source shows “No source installed” with `Open Sources` →
  `ProvidersHubScreen`.
- Removed the TMDB “Play your own file” card and every local-file fallback from
  the title page. TMDB play also goes through installed sources; TMDB remains
  metadata/artwork only.
- `LocalVideoPlayerScreen` no longer auto-opens a picker and the picker
  scaffold is gone. Constructing it without a source or file shows
  “No video source”. Download playback (`filePath`) and resolved stream
  ladders are unchanged.
- Tests: `batch_a2_m7_test` now asserts the no-source state,
  `batch_a6_m3_test` asserts the movie page has no local card, and
  `source_capability_test` adds “detail Play never falls back to the local
  picker”. Analyzer clean; the three affected files pass (30 tests).
- Verification: full suite, rebuilt profile APK and on-device Play check in
  progress.

### 8 Dec 2026 — Installed sources now resolve and play (uncommitted)

- Live-device prefs showed the real reason Play said “No source installed”:
  AnimePahe, AniVortex and MovieBoxProvider each had a downloaded `.cs3` path
  and provider name, but the older repository entries had no `pluginUrl`.
  `SourceAutoResolver.isRunnable` required `pluginUrl`, so all three installed
  sources were filtered out before any search.
- `isRunnable` now treats a saved extension path as the only requirement.
  `SourceAutoResolver.ensureReady` loads the `.cs3` in the native host before
  searching, because the host keeps plugins in memory only and a process
  restart otherwise left an installed source unsearchable. The provider name
  returned by the load is written back to the source prefs.
- `TitleDetailScreen` calls `ensureReady` again before resolving links, so a
  cached match still works after a restart. The no-source dialog now says
  “Source needs setup” when sources are installed but their extension file is
  missing, instead of claiming nothing is installed.
- Installing a CloudStream source with an old, URL-less repository entry now
  re-reads the repository manifest once and downloads the real `.cs3`. A failed
  install no longer silently marks the source installed. Installed entries
  without a binary show a “Setup” pill in Sources.
- Every episode row now plays: AniList official listings previously had no tap
  handler and their detail text said “browser only”. Rows now call the same
  source/ episode playback path as derived rows, and use a play icon.
- Play shows “Searching…” with a spinner while the sweep/links are in flight.
- On-device: after a real process restart, pressing Play on Overgeared loaded
  the saved AniVortex `.cs3`, found the title, and opened the in-app player with
  an AniVortex 1080p stream; ExoPlayer initialized the H.264/AAC decoders and
  audio started. A later attempt returned HTTP 400 from that mirror, so the
  player now auto-tries the next link in the resolved ladder before showing an
  error. The detail card read “Found “Overgeared” on AniVortex / 12 episodes
  ready”.
- `PlaybackSource.firstUntriedIndex` plus `_failCurrentSource` move past a dead
  mirror without opening Sources; the error page only appears once the whole
  ladder failed. Covered by a unit test in `player_controls_test`.
- Verification pending: full suite, rebuilt profile APK, sustained Play/episode
  tap on `RZ8N824RNGF` (the first run was interrupted by stray taps).

### 8 Dec 2026 — verification checkpoint (analyze + full suite + profile APK)

- `flutter analyze --no-pub`: clean (0 issues, 111.2 s).
- `flutter test --no-pub`: **547 passed** (suite grew from 518 with the
  capability/player/HLS/reader tests).
- Profile APK rebuilt with `--dart-define-from-file=env/dev.json` at 22:55:
  `build\app\outputs\flutter-apk\app-profile.apk`, 194,369,580 B (185.4 MB),
  SHA-256 `5156EBFC19249E3CEA3A60F290E5677829E0B09214B8C84CAA87853367319196`.
  This build contains every uncommitted change, including the final
  `source_widgets.dart` prefs-subtitle edit.
- `adb devices -l`: empty — `RZ8N824RNGF` is disconnected, so install and the
  on-device checks below are still pending. Do not claim device verification yet.
- Pending on reconnect: install `app-profile.apk` with `-r -d`; metadata
  separation (MOVEXA empty, Metadata row, Source Health without TMDB/AniList);
  sustained Play/episode tap from a cold process; Downloads screen with a real
  extension download; DoH log check; `/sdcard/MOVEXA_TEST/` cleanup.


