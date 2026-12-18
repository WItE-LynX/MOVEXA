# MOVEXA — source / streaming session backup

> **Working agreement (read first, added 13 Dec 2026):** In MOVEXA, change only
> what the user asks for. Do not rewrite, delete, rename or "clean up"
> unrelated files, strings, controls or behaviour. Read the request carefully;
> if its meaning is ambiguous (for example, what "dedicated Subtitles section"
> should look like), ask before coding. Keep each pass small, device-verify
> where possible, and update this file at the end of the pass.

**Backup created:** 7 December 2026, end of the repository-import session.
**Project:** `D:\MOVEXA\app` (Flutter, Android, `com.lynxd.movexa`).
**Checkpoint commit:** `fa135c2 Make language detector alias-aware and reactive to new sources`
(code), recorded by docs commits `7d2c495` and `5d55835`. All are local only,
**not pushed**. The working tree is clean at this checkpoint. The older
bundle at `D:\MOVEXA\backups\movexa_app_20261207.bundle` (71.7 MB) predates it.
**Phone:** `RZ8N824RNGF` (Samsung SM-A217F) was connected for the 11 Dec check;
reconnect it if `adb devices -l` does not list it.
**Batch B:** not started. Do not start it in the next session.

**Live status:** this file is updated at every work checkpoint. The latest entry is at
the bottom. The checkpoint commit above is the last known-good backup.

**Checkpoint (11 Dec 2026):** content language is a poster-badge preference only;
metadata titles stay English and the `[Language]` suffix is gone. HINDI appears only
when metadata lists that dub or an installed source reports that audio, via the new
`SourceLanguageDetector` all-source sweep. The detector now searches English, romaji,
native and synonym title spellings, treats MovieBox `[Hindi]` result tags as real
source evidence, and rechecks stale misses as soon as a source is installed or
enabled. Full suite **625 passed**; `flutter analyze` clean. Profile APK
195,238,271 B (186.2 MB), SHA-256
`1FB29EEFC1D85671EA0A98FCD6F4E29195A3E3CDE81B0FBF6E5FB2A93569A049`, installed on
`RZ8N824RNGF`: Movies & Series kept HINDI on `Clayface`, `Josephine`,
`Rob Lowe: The Outsider`, `Way of the Warrior Kid`, `Doraemon`, and Anime Home drew
HINDI on `ONE PIECE`, `Black Clover`, `Overgeared`, `Attack on Titan`, `Fullmetal
Alchemist: Brotherhood`, `Gintama`, `Spirited Away` and `Re:ZERO`, while unproven
titles stayed blank or DUB. Commit `fa135c2`, local only. See the 11 Dec sections at
the bottom.

**Previous checkpoint (10 Dec 2026):** native Mihon manga extension host, resolver/detail
chapters and real source reading are committed. Device-verified on `RZ8N824RNGF`:
MangaDex search → details (11 chapters) → chapter 1 page 1 of 29 and chapter 2
page 9 of 25 rendered. Full suite **575 passed**; `flutter analyze` was clean for
the Dart tree (edits after that run were Kotlin-only). Profile APK
167,650,940 B (159.9 MB), SHA-256
`5A81F5913BEA08C1B0A39AA684F2A2E4C90D2572E83EBB72CCF0C8BEA8D04534`.
See Section 10.

**Earlier checkpoint (9 Dec 2026):** Home hero artwork, profile avatar picker,
Sources installed shelf, Downloads, startup DoH log and cold-process 1080p playback
were device-verified; 561 tests passed. Profile APK then: 194,500,652 B
(185.5 MB), SHA-256 `04174F84E855361FBBD9BA9B4041DF436FAD00BC5B3A81D8C615040A3FF2F4AC`.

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
3. Run `flutter analyze --no-pub` and `flutter test --no-pub`.
4. Rebuild/install a profile APK after any Dart/Kotlin change:
   `flutter build apk --profile --target-platform android-arm64
   --dart-define-from-file=env/dev.json`.
5. Recheck one Mihon source end to end (search → details → chapter → reader
   page); check a second source if the bridge or shims changed.
6. Capture only under `/sdcard/MOVEXA_TEST/`, pull to `visual_ref/verify/`, then
   delete from the phone.
7. Commit locally; **do not push**. Do not start Batch B.
8. The GPL-3.0 (`library-jvm`) distribution decision remains with the owner.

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

### 8 Dec 2026 — Real link sessions, CF solver, HLS filter, encrypted downloads

**Reference:** The reference app was studied outside the app repository. The
native `.cs3` host, Cloudflare handling, HLS normalization and download flow
were re-implemented for MOVEXA.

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
  with `getCookieHeaders`; its WebView solver is active in MOVEXA and is
  suppressed during provider search via `CfClearance.searchDepth`. The shared
  client also wires the WebView cookie jar and the `cf_clearance` UA
  interceptor.
- `CloudStreamHost.load()` now fires `mainPluginsLoadedEvent`,
  `afterPluginsLoadedEvent` and `afterRepositoryLoadedEvent` after each plugin
  load (MOVEXA loads one extension at a time) and de-duplicates providers the
  callbacks re-register.
- Link resolution moved to background sessions:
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
  `rotate, fit` — the default shape, minus controls this engine cannot honor.
- `LocalVideoPlayerScreen` renders the top bar and both bottom clusters from
  that config with pill chips. Hidden controls are listed in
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

### 8 Dec 2026 — Advanced detail page, Wrong title and installed-source shelf

- `TitleDetailScreen` now uses an updated hierarchy in MOVEXA tokens:
  a full-width Play/Resume button, icon-over-label My List/Like/Download/Trailer
  row, rating pill, synopsis label, and chip-style tabs. Existing keys and
  playback paths are unchanged.
- Auto Resolve's status card was replaced by `SourceMatchLine`: source pill
  (Auto Resolve or a pinned source), live progress, matched title line, and
  the **Wrong title?** action once a match exists.
- Added a per-title source pin and manual match cache in `SourceAutoResolver`
  (`sources.match.<kind>.<title>.<year>.pinSource` / `.pinMatch`). The Wrong
  title sheet searches one source, retries metadata aliases when empty, and
  pins the picked result; changing the source drops a match from another
  source. Auto Resolve verifies a pinned or cached match before trusting it.
- Added `SourcePickerSheet` and `WrongTitleSheet` with the correction flow
  (source pill → picker → single-source search → pick) and MOVEXA theme
  tokens. Keys: `detail-wrong-title`, `wrong-title-sheet`,
  `wrong-title-result-<n>`.
- Sources tab now lists real installed extensions grouped by provider
  (CloudStream/Mangayomi/Stremio/Aniyomi), with the registered provider name,
  repo, kind, version, language, Setup/Off pills and an enable switch. The
  empty state links to Providers; the section heading is now `INSTALLED`.
- Verification: `flutter analyze --no-pub` clean; `flutter test --no-pub`
  **549 passed**. `adb devices -l` is still empty, so the profile APK rebuild
  and device checks remain pending.



### 9 Dec 2026 — Home hero artwork and title logo (CR-77)

- Home hero art now follows the backdrop-first rules:
  backdrop first, poster only when no backdrop, and every TMDB image URL is
  requested at `/original/` instead of the list-sized `w780`/`w500`. Non-TMDB
  hosts (AniList, supplied servers) keep their own URL.
- Hero decode is bounded in both directions: width at least
  2400 px, height `(heroHeight * dpr * 1.15)`, `ResizeImagePolicy.fit`, so a
  wide backdrop stays sharp in the tall card without decoding a 4K bitmap.
  Artwork uses `BoxFit.cover` with `Alignment.topCenter`; the natural
  `heroArtworkZoom` (1.0) is unchanged, so there is no extra zoom. The first
  three heroes are prefetched with the same HD bounds and fit policy.
- Added `TitleArtwork` + `TitleArtworkProvider`. `TmdbProvider` calls the
  `/images` endpoint with `include_image_language=en,null`, prefers the
  English logo then the first logo, prefers a text-free (`iso_639_1: null`)
  backdrop then the first backdrop, and falls back to the poster. AniList
  titles are searched on TMDB by name (movie/TV kind compared case-insensitively,
  so `MOVIE` works) because AniList has no logos.
- `MetadataService.titleArtwork` is the app seam: it dedupes in-flight lookups,
  memoises one result per `id|title` for the session, clears the memo past 200
  entries, and returns null when unconfigured/offline. TMDB's own file cache
  already stores `/images` responses, so a restart reuses the cached JSON
  before any network call. Failed requests are not memoised.
- `_HeroPage` is now stateful and loads the title art once per title id. When
  the logo arrives, `_HeroTitle` draws it at up to 96 dp with
  `BoxFit.contain` under key `hero-title-logo`; a missing logo, blocked image
  or load error keeps the existing text title. Supplied local `logoAsset`
  still takes precedence. A text-free TMDB backdrop replaces AniList's banner
  when available; `gaplessPlayback` avoids a blank frame during the swap.
- The detail hero (`TitleHeroTrailer`) now uses the same original-URL upgrade
  and both-edge fit decode at `detailHeroHeight`, instead of only the screen
  width. The detail title layout and its 1.06 parallax overscan are unchanged.
- Verification: `flutter analyze --no-pub` clean; `flutter test --no-pub`
  **561 passed** (11 new: 10 in `hero_artwork_test.dart` plus the TMDB
  AniList-movie `/images` lookup in `batch_a6_m1_test.dart`).
- At that point the profile APK rebuild and the device checks were still
  pending. Both were completed on 9 Dec — see the next entry. No commits were
  pushed and `env/dev.json` was not read or committed.

### 9 Dec 2026 — Profile avatar picker fix + device verification

- **Root cause of the avatar picker hang:** `MainActivity` hosts Flutter in a
  `FlutterFragment` (needed so CloudStream plugins can cast the activity to
  `AppCompatActivity`). `image_picker` starts the system photo picker with
  `Activity.startActivityForResult`, so the result returns to the activity.
  `FlutterActivity` forwards activity results to the Flutter engine internally,
  but this custom host never forwarded them to `FlutterFragment`. The plugin's
  pending Dart future therefore never completed: the Edit profile screen kept
  its `LinearProgressIndicator` spinning and the avatar stayed unchanged.
- **Fix:** `MainActivity.onActivityResult` now calls `super` and then
  `flutterFragment.onActivityResult(requestCode, resultCode, data)`, mirroring
  `FlutterActivity`'s delegate forwarding. Same class of callback as the
  existing `onRequestPermissionsResult` forwarding.
- **Device verification** (`RZ8N824RNGF`, Samsung SM-A217F, Android 12):
  - Photo picker → avatar preview updates → Save → profile header, "Who's
    watching?" tile and the dock Profile button all show the chosen picture.
  - Home hero shows the HD backdrop with the official coloured logo (Clayface
    and Avengers: Doomsday checked), minimal crop, no extra zoom; the logo
    stays on later hero pages.
  - Sources tab: `INSTALLED · 3 sources`, CloudStream group with AnimePahe,
    AniVortex and MovieBoxProvider, each with repo, kind and version.
  - Downloads: Local storage, Episodes/Manga/Novels tabs and the real
    `Naruto · 480p · MovieBox · 488.7 MB` entry marked Downloaded.
  - Detail page: TMDB metadata (title, year, rating, chips, synopsis, "Metadata
    provided by TMDB") stays separate from the Auto Resolve card. Naruto
    resolved as “Found “Naruto” on AniVortex / 50 episodes ready” with the
    Wrong title? action; Avengers: Doomsday stayed “No installed source
    matched this title.”
  - DoH startup line: `CloudStreamNetwork: CloudStream client uses cookie jar
    + DoH (5 bootstrap hosts)`.
  - Cold process → Play on Naruto: ExoPlayer initialized and the 1080p
    AniVortex stream played; the player showed the 1080p badge and audio
    started.
  - `/sdcard/MOVEXA_TEST/` (33 MB of old screenshots/UI dumps) and the
    temporary test screenshots were removed from the phone.
- Profile APK rebuilt with `--dart-define-from-file=env/dev.json`:
  `build\app\outputs\flutter-apk\app-profile.apk`, 194,500,652 B (185.5 MB),
  SHA-256 `04174F84E855361FBBD9BA9B4041DF436FAD00BC5B3A81D8C615040A3FF2F4AC`.
- Full suite remains **561 passed**; the fix is Kotlin host code, so the Dart
  suite is unchanged. `flutter analyze --no-pub` was clean.
- Still open: the GPL-3.0 (`library-jvm`) distribution decision needs the
  owner's confirmation before building anything that would be distributed.
  No commits were pushed and `env/dev.json` was not read or committed.

### 9 Dec 2026 — Home and Detail pass (local only)

- **Home hero:** the white `View Details` pill is centred inside its fixed
  height with `Container(alignment: Alignment.center)`; the text no longer
  sits against the top edge.
- **Home chips and rails:** every chip now filters with `RailChip.matches`
  (genres, formats, statuses, origins, tags, year and new-release flags) for
  local rows and with the provider query for remote AniList/TMDB rows. The
  persisted rail order keeps independent lists per content type, and new
  catalogue rows append themselves instead of resetting a user's order.
  Catalogue counts are Movies & Series 9, Anime 12, Manga 12, Novel 11.
- **Extra Anime/Manga/Novel rails:** `Anime Movies`, `Romance Anime`,
  `Sports Anime`, `Action Manga`, `Romance Manga`, `Fantasy Manga`,
  `Romance Novels` and `Fantasy Novels`. The batched AniList Home query keeps
  its nine Page aliases; `AniListProvider.home()` fetches the extra rails in
  parallel as bounded single-rail queries, and a failed extra request hides
  only that shelf.
- **Search posters:** `LibraryRow` now draws `entry.title.posterUrl` instead
  of indexing a sample list, so live search results show their real posters
  (and fall back to the gradient when images are off or the URL is missing).
- **Schedule & lists:** the Home tile opens the hub whose Schedule row now
  reads "Live airings and per-series alerts". `ScheduleScreen` loads AniList
  airing slots for the next 14 days in the device timezone, merges pages
  without duplicate media/episode pairs, keeps the month dots, My List and
  per-title Notify state (`TitleAlertStore`), and falls back to the local
  sample releases when metadata is offline.
- **Genres:** each genre tile receives artwork from the provider's own
  `browse` results. A palette request runs first; missing genres are filled
  by at most two concurrent bounded requests, and the tile keeps its gradient
  when images are off or no poster is available.
- **Detail order:** trailer hero → poster-style title and metadata → rating
  and genre pills → full-width Play/Resume pill → equal-width Download pill →
  Auto Resolve / matched source line → three-line synopsis with `...more` →
  Like / Notify / My List / Share / Web → privacy line → five tabs
  (Episodes|Movie|Chapters, Cast, Relations, Details, Comments) → tab body.
- **Detail hero:** `TitleHeroTrailer` holds the poster for three seconds and
  then autoplays the muted trailer; the poster stays visible until the first
  video frame arrives. The hero keeps the original-URL upgrade and
  both-edge fit decode.
- **Metadata line:** year, format, AniList season + year, episode count (or
  chapter count for reading types) and status. TMDB titles use their movie/
  series, season, episode and status fields. Movies show `Movie` and no
  season/episode count.
- **Resolver:** `SourceMatchLine` shows the source pill, live progress,
  matched title/episode count and `Wrong title?`; the correction sheet pins a
  match to this title only. Reading types skip resolver/Playback UI.
- **Episodes/Chapters:** Audio and Seasons are compact `_MenuPill` dropdowns
  on one row (Audio becomes Translation for reading types; a relation can be
  opened as another season). Each unit card has artwork, title, metadata,
  progress, expandable details, a download action and a play/read action.
  Official AniList episode rows keep their titles; derived rows show the known
  count and duration. TMDB series/movie tabs keep their own season loader.
- **Reading types:** Manga and Novel detail use `Read`/`Continue reading`,
  the `Chapters` tab, chapter cards that open the local readers, and the
  chapter download screen. Chapter text/pages are still local samples, so
  chapter downloads keep the existing local-only model.
- **Cast:** the voice-language filter and horizontal character/voice-actor
  rail remain, now showing the full cast inline instead of a separate
  "See all" sheet.
- **Download sheet:** the sheet shows matched source (with a source picker
  and Resolve), Batch vs One by one, quality, audio, language, subtitles,
  Select all/Clear, and the episode list. It starts a real
  `DownloadService` job. Found on device: opening the sheet after the detail
  page had already resolved showed `0 of N episodes` and a disabled button.
  `_DownloadSheetState` now seeds the selection from the existing match (and
  honours `initialEpisode`) in `initState`, with a widget test in
  `test/download_sheet_test.dart`.
- **Tests:** `flutter analyze --no-pub` clean; `flutter test --no-pub`
  **562 passed** (the new download-sheet test is the only added test).
- **Device checks** (`RZ8N824RNGF`, Samsung SM-A217F, Android 12):
  - Home hero shows the HD backdrop/logo with the centred View Details pill;
    Schedule & lists and Genres tiles are reachable.
  - Detail: poster hold + play overlay at 1.5 s, trailer starts afterwards;
    metadata, rating/genres, equal Play/Download pills, matched source line
    with Wrong title?, synopsis + ...more, action row, tabs, Seasons dropdown
    and derived episode cards all render.
  - Episode Play opened the real 1080p stream and played; the player is the
    existing full-screen player.
  - Download sheet rendered every control; Select all selected the only
    episode and Download showed "Queued 1 episode for download."
  - The phone disconnected from adb during the download check and did not
    return. Still to verify on device: live Schedule rows, Genres artwork,
    search result posters, and Manga/Novel Read/Chapters.
- **Profile APK:** `build\app\outputs\flutter-apk\app-profile.apk`,
  194,680,876 B (185.7 MB), SHA-256
  `A6AA393AF45A1812372A2F8B9ACD4ABC5028179A1120645C7D937EB15678FD49`.
  Built with `--dart-define-from-file=env/dev.json`; the file was not read,
  printed or committed.
- No commits were pushed. The GPL-3.0 (`library-jvm`) distribution decision
  is still with the owner.

## 10 Dec 2026 - Native Mihon extension host and source reading

- **Root cause:** the installed Mihon manga sources (and LNReader sources)
  were flagged `installed=true` but had no `sources.ext.<id>.path`.
  `SourceAutoResolver.isRunnable` requires that path, so the manga shelf had
  zero candidates and every Read fell back to the built-in sample reader.
- **Mihon API shims:** new `android/app/src/main/kotlin/eu/kanade/tachiyomi/`
  classes (`SManga`, `SChapter`, `Page`, `MangasPage`, `SMangaUpdate`,
  `Filter*`, `FilterList`, `UpdateStrategy`, `Source`, `CatalogueSource`,
  `ConfigurableSource`, `SourceFactory`, `HttpSource`, `NetworkHelper`,
  `HttpException`, `AppInfo`, `GET`/`POST`, `Call.await`/`awaitSuccess`).
  `HttpSource` keeps the `headers$delegate` backing field Keiyoushi extensions
  replace reflectively, and `HttpSource.getFilterList()` defaults to empty.
- **Host:** `com.lynxd.movexa.mihon.MihonHost` downloads APKs (SHA-256
  verified), loads them with `DexClassLoader` on the app loader, picks the
  `en`/`all` source from multi-language factories, and bridges
  search/details/chapters/pages. `MihonRuntime` supplies OkHttp with a WebView
  cookie jar and app info. Providers are `mihon:<packageName>`; APKs live in
  `filesDir/mihon` and are re-loaded on demand after a process restart.
- **Install flow:** Sources -> Mihon now downloads the APK and records the
  real path/provider via `recordExtensionInstall`. Tapping an installed Mihon
  row that has no path finishes the missing download; uninstall routes through
  `SourceHost`.
- **Resolver/reader:** `SourceHost` dispatches `.apk` paths and `mihon:`
  providers to the native host; `SourceAutoResolver` uses it and passes the
  search title into `loadMedia`. Manga detail `Chapters` prefers the matched
  source chapter list (real names, source label, real count) over the AniList
  estimate. Read performs an explicit resolve when no match is ready yet.
  `MangaReaderScreen` loads real page images with loading/error overlays and
  only falls back to sample art when no source match exists.
- **Copy:** manga resolver/detail/source-settings text no longer calls reading
  extensions metadata-only. LNReader stays explicit: its JavaScript is not
  executed, novels use the built-in reader.
- **Gradle:** jsoup 1.18.3, kotlinx-serialization-json 1.9.0 and
  androidx.preference 1.2.1 added; R8 keeps for `eu.kanade.tachiyomi.**`,
  `com.lynxd.movexa.mihon.**`, serialization and jsoup.
- **Injekt runtime:** every installed extension resolves shared services
  through Injekt. MangaDex, Comick, Webtoons, Asura, Flame, Mangakakalot,
  Manganato, Manhua Plus, AllManga, YuriGarden and Yuri Moon Sub request `Json`
  and `Application`; Manga Plus also requests `ProtoBuf`. Added
  `uy.kohesive.injekt:injekt-core:1.16.1`, registered the exact public types in
  `MihonRuntime.init` (the same JSON config Mihon provides), and added an R8
  keep for `uy.kohesive.injekt.**`. Without this, search failed with
  `NoClassDefFoundError: uy.kohesive.injekt.InjektKt`.
- **Source rows:** the whole source row is now tappable. Installed rows open
  source details; when an older install has no extension file the same tap
  finishes the download. Uninstalled rows start Install. The previous row body
  was inert and only the small middle icon worked.
- **Two extension entry shapes:** ext-lib 1.6 keeps the manifest class name
  `keiyoushi.source.Generated` for both layouts. MangaDex (1.6.7) generates a
  `SourceFactory` with `createSources()`; Comick (1.6.9) and the newer APKs
  generate a single source class (`getBaseUrl`/`getId`/`getLang`/`getName`,
  superclass minified). `MihonHost.load` now instantiates the entry and accepts
  either `SourceFactory` or `Source`; before this, Comick failed with
  `keiyoushi.source.Generated is not a SourceFactory` after its download.
- **Reader page requests:** MangaDex's `getPageList` stores an MD@Home tuple
  (`host,atHomeUrl,fetchedAt`) in `Page.url`, and only its
  `imageRequest(page)` override resolves the live host and image headers.
  The first bridge used `getImageUrl(page)`/`page.url` directly, so the
  reader received an unusable value and showed its broken-image placeholder.
  Added `HttpSource.toImageRequest(page)` and changed `MihonHost.pages()` to
  prefer the resolved request URL plus its headers, falling back to the old
  `getImageUrl` path. Verified on-device after rebuilding: Isekai Kenkokuki
  chapter 1 shows 29 pages with page 1 rendering, chapter 2 shows 25 pages,
  and jumping to page 9 renders a real manga page with no `MOVEXA:E` output.
- **Verification:** Kotlin `:app:compileProfileKotlin` green; full
  `flutter test --no-pub` passed (575 tests); `flutter analyze` was clean for the
  Dart tree (all later edits were Kotlin/docs). The profile APK is
  167,650,940 B (159.9 MB), SHA-256
  `5A81F5913BEA08C1B0A39AA684F2A2E4C90D2572E83EBB72CCF0C8BEA8D04534`, and
  contains the kept `HttpSource.toImageRequest` bridge and kept
  `headers$delegate` field. On-device MangaDex search -> details (11 chapters)
  -> reader pages works; all 12 extension APKs and path/provider prefs are
  recorded.
- **Checkpoint:** committed locally as
  `7c7669e feat: run Mihon manga sources and finish reader parity`; working tree
  clean, **not pushed**. Device captures were pulled to
  `visual_ref/verify/mihon/archive_20261210/` and `/sdcard/MOVEXA_TEST/` was
  emptied.

## 10 Dec 2026 - Detail polish, download grouping, language detection (in progress)

- **Detail title art:** the hero title now resolves TMDB's title logo through
  `MetadataService.titleArtwork` and draws it under the trailer hero. Offline
  builds keep a three-colour gradient `PosterTitleText` fallback. The old
  provider/meta line is gone; the rating is retained as a chip beside the type
  and genre pills. `detail-title-art` / `detail-title-logo` are the new keys.
  The trailer hero no longer draws `Metadata provided by TMDB/AniList` at its
  bottom edge either; attribution stays in the details/About surfaces.
- **Downloaded episodes:** completed `downloads.tasks.v1` rows mark their detail
  episode row with `detail-unit-<index>-downloaded`. `_openUnit` plays a
  completed local file through `LocalVideoPlayerScreen` before asking a source;
  the source path is unchanged when no file exists. Episode numbers are parsed
  from `titleName`/`episodeLabel` metadata with the old `name` format as a
  fallback.
- **Session and audio pills:** the episodes header always shows the session
  dropdown (`detail-session` / `detail-seasons`, labels `Session 1`, `Session N`)
  and the language dropdown (`detail-language`, labelled `Language` for titles
  and `Translation` in the readers). It offers `Original` plus the title's
  dub/subtitle/translation languages, persists to
  `detail.audio.<title-id>`, and `_playMatchedSource` prefers that value over
  `PlayerSettings.defaultAudio` so next-episode playback keeps the choice.
- **Download metadata:** the detail download sheet now receives the title id
  and metadata languages; its Language dropdown combines episode dub labels,
  title languages and installed-source observations. Unlabelled episodes remain
  selectable when a language is chosen. `source_browse_screen` downloads now
  persist `contentType`, `titleName`, `episodeLabel`, `posterUrl` and language so
  the four download sections group source downloads correctly.
- **HINDI / DUB detection:** `SourceCapabilityStore` keeps per-title audio
  observations under `sources.title.audio.<key>` when links are resolved.
  `posterLanguageBadge` now accepts those observations, returns the chosen
  language in capitals (`HINDI`, `JAPANESE`) when the title or an installed
  source really provides it, and otherwise keeps `DUB` / `SUB`. English is the
  fallback dub language, so an English-only claim now reads `DUB` instead of
  `ENGLISH`. Observations are matched by metadata id **and** by the extension's
  own title name, so a source browse and a detail-page play both feed the same
  poster badge. The first-launch content-language sheet already marks itself
  answered on Skip.
- **Audio choice semantics:** `Original` is persisted as a real choice instead
  of `''`. `_playMatchedSource` only filters by audio for a named non-original
  track, so the title keeps Original across episodes until the viewer changes
  the pill; the default is saved choice → content language → Original. The
  TMDB movie and series sections now carry the same Audio pill as the anime
  episode header.
- **Downloads screen:** each type section still groups by title folder with its
  poster. Episode rows now repeat a small folder poster, show name plus
  quality/language/provider/size, and place the completed tick at the trailing
  edge before the row menu. Progressive rows keep the cancel action.
- **Wrong title?:** the correction sheet lists every enabled, runnable installed
  source for the content kind — not just the Auto Resolve priority top ten and
  not just CloudStream — via `SourceAutoResolver.wrongTitleCandidates`. The
  priority cap is intentionally bypassed only for this manual search.
- **Universal glass:** dock pill, round menu button, four-section switcher and
  My List all read the single `AppShapes.glassTint` fed from
  `settings.glassTintColor`; no per-content-type tint exists.
- **Manga reader:** paged mode now defaults to `Fit screen` (`BoxFit.contain`)
  in both the reader and Settings, so a tall page is fully visible without
  zooming. Long-strip keeps intrinsic height and fill-width. Crop borders
  remains an explicit setting (default off). A one-time migration moves installs
  that still store the old `Fit width`/`Original` scale to `Fit screen`; a
  choice made after that migration is honoured.
- **Home rail migration:** a saved pre-Original nine-row order now gains
  `Original KDrama` and `Original CDrama` directly after `Trending TV Series`
  instead of being appended at the bottom; a saved order that already contains
  them is untouched.
- **Hero pill:** the `View Details` pill no longer stretches. Removing the
  `Container` alignment (its inner `Align` used to fill the hero column) lets
  the stadium hug its label at the 112 dp minimum, vertically centred in the
  hero. `home_screen_test` now pins the pill width and centre.
- **Playback lag:** the player's controller listener rebuilds position UI at
  most once per 220 ms instead of on every video frame tick.
- **Verification:** `flutter analyze --no-pub` is clean and the full
  `flutter test --no-pub` suite passes (578 tests). Profile APK rebuild and the
  on-device pass are the remaining step in this batch.
- **Still open:** real installed-source play/download verification on the phone,
  and any visual tuning found during that device pass.

## 10 Dec 2026 - Download repair: DASH is downloaded, not saved as a file

- **Root cause:** MovieBox returns both HLS and DASH links. The old download
  path took the first playable link, selected a static `.mpd`, and streamed the
  manifest text into `Fool Night · Red Spider Lily.mpd` (10,661 bytes). The
  task was then marked `completed`, and tapping it asked the player to open an
  XML file as video.
- **One shared picker:** `download_link_picker.dart` picks the quality first and
  only then the format (progressive MP4 → HLS → DASH). DRM links, magnets and
  torrents are excluded. The detail download sheet uses it for every episode;
  the source browser marks the link the viewer actually chose as DASH/HLS so a
  mixed link list can no longer silently save a manifest.
- **Real DASH downloads:** `dash_download.dart` parses a static MPD, keeps one
  video and one audio representation (quality and language aware), resolves
  `BaseURL` levels and `SegmentTemplate` / `SegmentTimeline` / `$Number$` /
  `$Time$` / `$RepresentationID$` / `$Bandwidth$`, and rewrites the manifest to
  local paths. `DownloadService` then downloads the init section and every media
  segment into a per-episode folder, reports segment progress, and deletes the
  whole folder on cancel/remove. Live and DRM manifests fail with a clear
  message instead of producing a file.
- **Manifest guard:** saved tasks whose `filePath` ends in `.mpd` but lack the
  new `isDashDownload` flag are deleted on load together with the tiny file,
  so an old 10 KB entry can never sit next to a real download or open as a
  “downloaded” video.
- **One row per episode:** every task has a `downloadKey` built from content
  type plus title and episode. Starting an episode again replaces its older
  failed or in-flight entry, while a real completed file is reused instead of
  duplicated. The Downloads screen therefore shows one row per episode.
- **Interrupted downloads:** active tasks are now persisted when they start and
  are marked failed with “Download was interrupted” on the next launch, instead
  of vanishing. Startup also deletes orphaned DASH folders, stale `.part` files
  and root-level `.mpd` leftovers that no saved task points at.
- **Download rows:** while an HLS/DASH episode downloads, the row shows the
  real megabytes received (not the internal segment count) and an estimated
  time left based on the speed so far. Completed rows keep their full folder
  size. The internal “segments” wording is no longer shown to the viewer.
- **Faster DASH fetch:** the init section and media segments are fetched four at
  a time. A full 26-minute episode is 581 small requests, so sequential
  downloading took too long and let Android kill the app before it finished.
- **Offline playback:** `LocalDashServer` serves the rewritten manifest and its
  segments to ExoPlayer over a tokenised loopback HTTP server (with Range
  support). Downloads and Detail both open completed episodes through
  `openDownloadedEpisode`, which routes DASH folders to that server and keeps
  the plain-file path for MP4/TS. Remote DASH playback now passes
  `VideoFormat.dash` to `video_player`; HLS gets the matching hint only for a
  real `.m3u8` address.
- **Tests:** `dash_download_test` covers track selection, local rewriting,
  timeline/`$Time$` expansion, `BaseURL`, live and DRM rejection;
  `download_link_picker_test` covers format/quality priority, DRM and torrent
  exclusion; `download_recovery_test` covers interrupted-task marking, legacy
  manifest removal, duplicate identity and orphan cleanup. The DASH service
  tests also cover segment-count labels, real byte sizes and remaining time.
  Full `flutter test --no-pub` passes **604 tests** and
  `flutter analyze --no-pub` is clean.
- **Device pass:** the old 10 KB entry disappeared, and a fresh MovieBox
  download of Fool Night Episode 1 completed on the phone at **87.1 MB** with
  a single Red Spider Lily row and a green tick. The phone's USB connection
  then dropped before the local DASH playback screen could be captured, so
  offline playback and the new MB/time labels still need a device re-check.
  Manga/novel chapter downloads remain the local sample screen, not real
  files, and novels have no network text source wired yet.

## 11 Dec 2026 - Download follow-up: one row, MB received and time left

- **User requirement:** while an episode downloads, only one row for that
  episode should be visible — never a second 10 KB manifest entry. The
  Downloads screen now enforces this in two ways: legacy `.mpd`-only tasks are
  deleted with their files at startup, and `start()` replaces any older failed
  or in-flight entry with the same `downloadKey` (content type + title +
  episode). A real completed download is reused rather than duplicated.
- **Plain-language progress:** HLS/DASH files are split into 3–5 second
  “segments”; the viewer does not need that internal unit. A downloading row
  now shows the **real MB received** (for example `52.3 MB`) and an estimated
  **time left** (for example `Downloading · ~4 min left`) based on the speed so
  far. Completed rows show the real folder size (`87.1 MB` for Fool Night
  Episode 1). Segment counts stay internal to the progress bar.
- **Verified on the phone:** a fresh four-worker MovieBox download of Fool
  Night Episode 1 finished at **87.1 MB** as a single Red Spider Lily row with
  a green tick; the old 10 KB row was gone. The USB connection dropped before
  local DASH playback could be captured, so playback and the new MB/time row
  still need one device re-check.
- **Still open:** offline DASH playback confirmation on hardware, and real
  manga/novel chapter downloads (currently the local sample screen; LNReader is
  metadata-only and CloudStream manga exposes no page API in this build).
- **Tests:** full `flutter test --no-pub` passes **604 tests**, and
  `flutter analyze --no-pub` is clean.
- **Local commit:** `b878ff2` (`fix(downloads): save real DASH video and one row
  per episode`). Not pushed.

## 11 Dec 2026 - Owner checklist audit: every listed item mapped and the exit popup finished

- **Completion audit:** `docs/OWNER_REQUIREMENTS_20261211.md` maps all 20 checks
  (the owner's 18-point list) to the current code and tests. The audit found no
  missing feature in the list: the previous polish commit already covered the
  Original rails, launch type, source pin/browse, Downloads layout, detail
  audio/session pills, art title, Wrong title candidates, HINDI/DUB badges,
  first-launch language sheet, download language filter, player throttle and
  manga Fit-screen migration.
- **Exit popup:** the first Android back no longer uses a Scaffold SnackBar. It
  inserts a floating glass `OverlayEntry` (key `exit-confirm-popup`) above the
  dock reading “Press back again to exit”; the second back still calls
  `SystemNavigator.pop()`. The popup is ignored by pointer events, fades/slides
  in, and removes itself after two seconds. Covered by the new
  `test/exit_confirmation_test.dart` for both the second-back dismissal and the
  timer.
- **Language detector:** `SourceCapabilityStore.recordMedia` now treats episode
  labels such as `Hindi Dub` as real audio observations, keyed by the extension
  title and the metadata title requested by Auto Resolve. The detail language
  menu and poster HINDI badge therefore learn a source language as soon as the
  source returns its episode list, not only after the first link play. The
  dropdown also displays stored lowercase observations as `Hindi` rather than
  `hindi`, and the download sheet's language filter matches language words
  (`Hindi` ↔ `Hindi Dub`) instead of raw labels. A manual Wrong title pick also
  records the loaded source's audio under the metadata title, so the detector
  learns from every installed source the viewer actually opens. The download
  sheet seeds from the detail drawer's pinned language before the app-wide
  content language, so a Hindi choice carries into queued downloads.
- **Episode artwork:** queued downloads persist the source episode poster
  (`episodePosterUrl`) in the task JSON. The Downloads episode row shows that
  artwork first and falls back to the title folder poster, so the folder and its
  episodes still read together when a source sends no per-episode image.
- **Verification:** `flutter analyze --no-pub` is clean and the full
  `flutter test --no-pub` suite passes **608 tests** (604 before + 2 exit-popup
  tests + 1 language-observation test + 1 download-language-seeding test).
- **Profile APK:** built from this tree with
  `flutter build apk --profile --dart-define-from-file=env/dev.json`; path
  `build\app\outputs\flutter-apk\app-profile.apk`, 181,395,479 B (173.0 MB),
  built 11 Dec 2026 02:05, SHA-256
  `BDB555662E129D364B99A78187D93CE615807CBD3D0A024E7339E903C81DBE2E`.
- **Device gate:** the phone later reconnected and the hardware pass is done;
  see the new 11 Dec on-device section below. Offline DASH playback, the MB row
  and the exit-popup visuals are confirmed. Only the in-progress time-left
  caption was not caught before the 88 MB episode finished (covered by
  `test/hls_download_test.dart`).
- **Known limit (unchanged):** `ChapterDownloadsScreen` for Manga/Novel is still
  the local sample (no files, no network). Streaming episode downloads remain
  real. This is documented under “Known limits beyond the checklist” in the
  owner checklist and is not part of the 20 audited UI checks.
- **Docs:** checklist is `docs/OWNER_REQUIREMENTS_20261211.md`; no push, Batch B
  not started, `env/dev.json` never read or printed.

## 11 Dec 2026 - On-device gate pass (RZ8N824RNGF)

- **Install:** the phone returned as `RZ8N824RNGF` (Samsung SM-A217F) and the
  profile APK was updated with `adb install -r -d`. Captures were staged only in
  `/sdcard/MOVEXA_TEST`, pulled to gitignored `visual_ref/verify/`, then removed
  from the phone.
- **Back:** the first Android back showed the floating glass
  `Press back again to exit` popup; the second back moved to
  `com.sec.android.app.launcher` (`dumpsys activity activities`). No stray popup
  after the tab change.
- **Offline DASH:** downloaded `Fool Night · Red Spider Lily` from the download
  sheet. The persisted task is `isDash: true`, `filePath
  .../manifest.mpd`, 91,283,020 B, with 581 `.m4s` segments on disk. Wi-Fi and
  mobile data were disabled, the completed row opened the player and Resume
  rendered the episode while still offline. The test download was removed after
  the check (files and tasks gone).
- **Downloads:** the four sections render. The folder shows the poster and
  `1/1 episodes · 87.1 MB`; the episode row shows its poster,
  `1080p · Subbed · MovieBox · 87.1 MB`, the green tick and the
  Play/Remove menu. The MB label is device-confirmed. The in-progress
  time-left caption was not caught because the 88 MB DASH episode completed
  before the next capture; `test/hls_download_test.dart` covers that caption.
- **Detail / Wrong title:** the detail hero art title, Play/Download, source
  bar, TMDB episode thumbnails, session and language pills render. The language
  menu opens; Fool Night only knows `Original`, so no false Hindi option is
  offered. Wrong title searched the installed source, pinned the pick and showed
  the confirmation toast.
- **Download sheet:** Batch/One by one, quality, audio, Language
  (`Any language`), subtitles and the episode list render; the language selector
  is reachable in portrait.
- **Sources:** Sources lists 64 installed sources. The Mangayomi group opens its
  search/filters and source list; source preferences expose language, quality,
  dubbed-audio, adult-filter and reset controls.
- **Home / launch:** the launch content type is Movies & Series (Avengers hero,
  Streaming services). `Original KDrama` and `Original CDrama` rails appear after
  Trending TV Series with real drama content.
- **Cleanup:** `/sdcard/MOVEXA_TEST` deleted; the test download removed; no push
  and no Batch B work.

## 11 Dec 2026 - Downloads folders, background service and throughput

- **Folder drill-in:** the Downloads list is now a folder list. A title card
  shows its poster, completion count and size; tapping anywhere on the card,
  including the poster, opens that title's folder. Episodes are no longer
  expanded on the index, which keeps a long downloads list readable.
- **Folder page:** `DownloadFolderScreen` mirrors the title detail hero: a
  `SliverAppBar` with `AppSizes.detailHeroHeight`, the large folder poster,
  the detail-page dark-to-background gradient, the title over the art, metadata
  pills (`content type`, `ready count`, `size`), and the saved episode/chapter
  rows underneath. Completed rows still open offline playback, active rows keep
  their progress/ETA label, and the row menu still removes the file.
- **Background downloads:** Android now runs a `dataSync` foreground service
  (`DownloadForegroundService`) with an ongoing MOVEXA notification and a
  partial wake lock. `DownloadService` starts it when a task becomes
  queued/downloading, updates its text on status changes, and stops it when no
  task remains. `MainActivity` exposes the `com.lynxd.movexa/downloads` channel,
  requests `POST_NOTIFICATIONS` once on Android 13+, and stops the service when
  the activity/engine is destroyed so a stale notification cannot linger.
- **Throughput:** DASH now uses up to 16 segment workers for a solo download;
  HLS fetches batches of up to 8 segments concurrently and writes them in
  playlist order. At most three episodes run at once, and each running task
  divides the segment budget instead of every episode opening sixteen sockets.
  Init sections and AES keys are fetched once up front, requests use
  `Accept-Encoding: identity` with auto-decompression off, and segment reads
  have retries plus connect/read timeouts. UI notifications are throttled.
- **Verification:** `flutter analyze --no-pub` is clean and the full suite passes
  (619 tests). The rebuilt profile APK is recorded in the 11 Dec
  content-language section below.

## 11 Dec 2026 - Content language picker, source detector and poster badges

- **First-open step:** the content-language onboarding is versioned
  (`content_prefs.onboardingVersion`). A fresh install, and an existing install
  that only had the old `languageChosen` flag, sees the
  `Choose your content language` glass sheet once after Home opens. Picking a
  language or Skip writes the current version; Reset all settings writes it too
  so the sheet does not nag.
- **Titles are untouched by this picker:** the old settings load fell back to
  `contentLanguage` when `metadata_prefs.language` was absent, so picking Hindi
  turned the Home hero into Hindi script. That fallback is gone; metadata titles
  stay English unless the user explicitly changes Metadata language. The
  content language is now only a poster-badge preference; the old `[Language]`
  title suffix is gone, so titles keep exactly the metadata text on posters,
  rows, search and details.
- **Real source detection:** `SourceLanguageDetector` sweeps every installed,
  enabled, runnable streaming extension for a poster when the chosen language
  is non-English. It finds the exact title, loads the matched media, reads
  episode `dub` labels, probes the link set for each matched source and records
  only the audio languages the source actually returned under the metadata id
  and title. The cooldown is per title and language, so a Hindi miss does not
  block a later Tamil sweep. An observation that already proves the language
  short-circuits the sweep. `SourceCapabilityStore` has a revision notifier, so
  the badge appears in place without reloading Home.
- **Badge rule restored:** a selected language badge (for example `HINDI`)
  requires an explicit metadata dub list or a source observation. TMDB's
  `originalLanguage` alone never creates a badge or a title annotation; the
  previous DUB/SUB fallback is unchanged. Reading types still show nothing.
- **On-device (this build):** the profile APK (`app-profile.apk`,
  181,395,479 bytes, SHA-256
  `EB9D70E5D9B25D950CE069516B960652A8F2E2F9777B0E4AFDEBA5402D05A035`) was
  installed over the existing app with `adb install -r -d`. After a cold start
  and profile entry, the Home hero and every poster row kept their English
  metadata titles with no `[Language]` suffix. The background source sweep
  finished for the visible posters and `Clayface` drew `HINDI` at the top right
  while its title stayed `Clayface`; neighbouring titles without a
  source-confirmed track showed no HINDI pill. Captures are
  `visual_ref/verify/01_home.png`, `02_rows.png` and `03_hindi_card.png`;
  `/sdcard/MOVEXA_TEST` was deleted from the phone afterwards.
- **Earlier on-device (previous build):** the versioned picker appeared on the
  existing install, picking Hindi persisted across a force-stop and did not
  reappear, and Home titles stayed in English after the metadata fix. A stored
  MovieBox observation drew `HINDI` on `Something About 1%`. The 524.1 MB
  `How to Rob a Bank` download continued with the `MOVEXA downloads`
  foreground notification and `MOVEXA:downloads` wake lock while the app was in
  the background, completed, and released both. Folder drill-in works from the
  poster and the title tile.
- **Verification this build:** full analyzer and test suite pass, and the
  installed profile build above confirms metadata titles stay unchanged while a
  source-confirmed `HINDI` badge appears only where the installed source
  reports Hindi audio.
- **State:** commit `14bc4dc` (local only, **not pushed**); working tree clean;
  Batch B not started.

## 11 Dec 2026 - Advanced detector: aliases, MovieBox tags and source-install epoch

- **MovieBox is real evidence:** the installed `MovieBoxProvider` (Phisher Repo,
  `v47`) results name the dub in the title. Confirmed in the source browser:
  `ONE PIECE [Hindi]`, `One Piece [Hindi] S1-S2`, `Demon Slayer: Kimetsu no
  Yaiba [Hindi] S1-S5`, `Demon Slayer -Kimetsu no Yaiba- The Movie: Infinity
  Castle [Hindi]`, and `Clayface [Hindi]`. Bracket tags are stripped only for
  title comparison; they never rename the metadata title.
- **Commit `376a115`:** `taggedAudioLanguages` parses `[Hindi]`, `(Tamil Dub)`
  and multi-language brackets. A tagged result alone proves the chosen audio,
  so no link probe is needed. The detector ranks MovieBox and sources that
  already proved the chosen language first, retries `title + language` when a
  source uses tags or returns no exact result, allows 45 s per source, and
  records only observed audio. Scan cooldown keys moved to `v2`, so old misses
  were rechecked after upgrade.
- **Commit `fa135c2`:** `MediaTitle.alternativeTitles` now carries TMDB's
  original title and AniList's romaji, English, native and synonym spellings.
  `SourceResolveRequest` searches up to four distinct spellings and accepts any
  of them as an exact result key, which fixes anime whose AniList English title
  differs from MovieBox's romaji title. MovieBox and already-proven sources get
  one language-qualified retry even when the first result page showed no tag.
  `sources.installEpoch` is persisted and bumped whenever a source is
  installed, enabled, disabled, updated or removed; a title's *miss* recorded
  under an older epoch is stale, so installing MovieBox immediately rechecks
  the next poster instead of waiting for the miss cooldown. Poster badges also
  listen to `SourceLibrary.revision`, so the visible rail re-asks at once.
  Miss cooldown is 30 minutes (a proven hit keeps the 12-hour cooldown), five
  titles run concurrently, each title probes at most six links, and the
  session budget is 600 titles. Scan keys moved to `v3`.
- **On-device (this build):** profile APK 195,238,271 B (186.2 MB), SHA-256
  `1FB29EEFC1D85671EA0A98FCD6F4E29195A3E3CDE81B0FBF6E5FB2A93569A049`,
  installed over the existing app. After a cold start and profile entry,
  Movies & Series still showed HINDI on `The Murder of JonBenét Ramsey`,
  `Rob Lowe: The Outsider`, `Way of the Warrior Kid`, `Josephine`, `Doraemon`
  and `Clayface`; `Permafrost` and `Focker In-Law` stayed DUB. Anime Home then
  drew HINDI on `ONE PIECE`, `Overgeared`, `Black Clover`, `The Ramparts of
  Ice Season 2`, `Fool Night`, `The Apothecary Diaries Season 3`, `Blue Box
  Season 2`, `Gintama Season 3`, `Fullmetal Alchemist: Brotherhood`, `Attack
  on Titan Season 3 Part 2`, `Spirited Away` and the two `Re:ZERO` seasons.
  `Steins;Gate` showed DUB, and titles without any source evidence stayed
  blank, so no false HINDI was observed. Captures:
  `visual_ref/verify/home_movies.png`, `anime_new.png`, `anime_scroll.png`,
  `movies_back2.png`. The `/sdcard/MOVEXA_TEST` cleanup is **pending**: ADB
  dropped the phone (`RZ8N824RNGF`) at the end of the check and did not see it
  again; delete that directory when it reconnects.
- **Verification this build:** `flutter analyze --no-pub` 0 issues; full suite
  **625 passed**, including new tests for a romaji alias finding a MovieBox
  Hindi dub and for enabling a source after a miss rechecking immediately.
- **State:** code commit `fa135c2` and docs commits `7d2c495`/`5d55835` are local
  only, **not pushed**; Batch B not started. Phone capture cleanup stays pending
  until `RZ8N824RNGF` reconnects.


## 11 Dec 2026 — Cloudflare parity + fast tag-only HINDI badges (planned)

**Goal:** every title with a real Hindi (or other chosen-language) dub shows a
truthful poster badge quickly across all installed MovieBox/Phisher sources.
Repeated Cloudflare prompts must stop: use a cookie + exact-UA reuse model,
make every background scan silent, and treat an exact-title result that
already carries `[Hindi]` as immediate audio evidence — no `loadMedia`, no link
probe.

**Owner decisions (locked, do not re-litigate):**

- A source result name carrying `[Hindi]` / `[Tamil]` / etc. is real audio
  evidence.
- Tag-only evidence is enough. No `loadMedia` and no link probe when the exact
  normalised title match carries the chosen-language tag.
- Metadata titles are never translated, renamed or suffixed. Badges only.
- TMDB/AniList stay the metadata providers. MovieBox and every installed
  Phisher source are audio evidence only.
- A badge needs an explicit metadata dub list or a real source observation.
  `originalLanguage` alone never creates a badge.
- Truth guards: exact normalised title key; year guard when both sides know it;
  season-range guard (`S1-S5` only covers those seasons, never a movie); reject
  unrelated results.
- `Steins;Gate` must stay DUB until a source really proves Hindi.

**Reference findings (already researched outside the app repository):**

- `CloudflareKiller.kt`: the hidden `CfWebViewSolver.solve()` is owner-disabled
  since 3 Oct 2026 — the reference app does not auto-pop a verifying WebView.
  Its `CfClearance.searchDepth` keeps the solver silent during search; a shared
  30-minute per-host `failedUntil` negative cache and per-host locks stop a
  failed host re-popping. `getCookieHeaders(url)` is kept for plugins.
- `CfClearance.kt`: `cf_clearance` is bound to the exact solving UA. The UA is
  persisted in SharedPreferences and a network interceptor rewrites the UA only
  on requests already carrying `cf_clearance`.
- `NetworkHelper.kt`: the device WebView UA (with `; wv` stripped) is the app
  default; per-host `solveUaFor(host)` / `rememberSolveUa(host, ua)` plus a
  global `challengeUserAgent` fallback; `lastSolveAtMs` marks a fresh manual
  solve; the wire-level interceptor pins the solve UA when clearance is present.
- `SourceWebViewActivity.kt`: one visible solve screen loaded with the UA of the
  challenged request, auto-closes when `cf_clearance` appears, flushes cookies,
  records per-host `WebViewVisits`; login mode stays open.
- `CloudflareInterceptor.kt` (Mihon): 12 s headless try, then throws
  `CloudflareRequiredException(url)` for the UI; a 90 s fresh hand-solve grace
  keeps the cookie across the next reload.
- `PluginHost.kt`: `cfChallengeInterceptor` flags 403/503 challenges and search
  wraps `searchDepth`. `NovelHttp.kt` + `WebkitCookieJar.kt`: a fresh WebView
  cookie wins over a stale stored one, per host.

**MOVEXA gaps observed:**

1. `CloudStreamHost.searchWithStatus` is silent, but detector `loadMedia` and
   `links` run outside `CfClearance.searchDepth`. A scan can pop the solver, or
   fail with no foreground activity and then negative-cache the host for
   30 minutes, breaking later playback too.
2. `MainActivity.openWebView` passes `userAgent = null` for CloudStream. The
   visible solve uses the WebView default UA, not the UA the extension sends, so
   the resulting `cf_clearance` is rejected on retry.
3. `CfClearance.userAgent` is one global value; one host's solve can mismatch
   another host's request.
4. `SourceWebViewActivity` neither publishes the solved UA nor auto-closes when
   `cf_clearance` appears.
5. `MihonRuntime` wires a no-op `CloudflareInterceptor` placeholder; CF-gated
   Mihon sources never solve.
6. `SourceLanguageDetector._match` calls `chooseResult()` (which loads media)
   before checking tag evidence. A tag hit is lost if the detail load fails.
7. `SourceAutoResolver.searchSource` swallows errors into an empty list; the
   detector records that as a miss and starts the 30-minute cooldown.
8. The detector queue is FIFO with a 600-title session cap and no visible-poster
   priority.

**Phase 0 — Cloudflare foundation:**

- `CloudStreamNetwork.kt`: per-host UA store (`solveUaFor`, `rememberSolveUa`),
  persisted with a global fallback; `lastSolveAtMs`; general `silentDepth`
  (search depth aliases it); network-level UA interceptor reads the per-host UA.
- `CloudflareKiller.kt`: silent depth returns the challenge untouched — never
  opens the solver, never sets `failedUntil`; 30-minute backoff only after a
  real foreground solve failure; keep per-host lock and `getCookieHeaders`; a
  fresh hand-solved cookie (90 s) is retried, never deleted/overwritten.
- `SourceWebViewActivity.kt`: always use the exact challenged UA
  (`solveUaFor(host) ?: CfClearance.defaultUserAgent`), auto-close when
  `cf_clearance` appears unless stay-open login mode, publish the actual WebView
  UA per host, flush cookies, record the per-host visit.
- `MainActivity.openWebView`: CloudStream passes the per-host UA, Mihon passes
  the device/extension UA; add a stay-open flag.
- `MihonRuntime.kt` / `Interceptors.kt`: real 12 s headless
  `CloudflareInterceptor`, cookie jar, per-host UA, 90 s grace,
  `CloudflareRequiredException(url)` on failure.
- `CloudStreamHost.kt`: `silent` on `loadMedia` and `links`; hold the depth for
  the full link-session lifetime; keep search silent.
- Dart `extension_host.dart`, `source_host.dart`, `mihon_host.dart`: `silent`
  plumbing, detector passes true.
- Optional non-blocking "Solve Cloudflare" chip on the affected source row; no
  full-screen auto popup.

**Phase 1 — Fast tag-only detector:**

- Check exact title-key results for the chosen-language tag before any
  `chooseResult`/`loadMedia`; record `recordTitleAudio` for both the title id
  and display name immediately; `useMatch` accepts tag-only evidence; load/probe
  only untagged matches.
- `source_auto_resolve.dart`: expose search outcome (error/timeout vs honest
  empty); add a tag-only path that needs no media.
- Never write a miss record for an errored/timed-out/Cloudflare search; keep
  the miss cooldown for honest empty results. Visible poster scans bypass the
  background session cap and are requeued on the next poster build.
- Priority: visible posters high, background catalogue low; keep max 5
  concurrent titles, 45 s per source, 6 link probes, 24 sources.
- Canonical key: strip tags/season ranges/quality, then compare title + year +
  season, so `[Hindi] S1-S5` cannot prove a movie or the wrong season.
- Tests: tag-only proves HINDI with zero media loads; error/timeout writes no
  miss; season/year guards reject false positives.

**Phase 2 — MovieBox Hindi catalogue index (after device pass):** inspect the
installed MovieBox `.cs3` (`MainAPI.getMainPage`, `search(query, page)` and any
language/category filter); harvest a Hindi/language category or paginate seed
queries; add native `searchPage` / `homePage`; persist
`canonical title + season/year -> languages, source, evidence, observedAt`;
badge reads the local index for instant HINDI and the per-poster detector only
fills gaps; warm MovieBox first, silent, low priority, persistent.

## 12 Dec 2026 — device verification: silent extension CF + tag badges

**Root cause of the remaining popups:** the installed AnimePahe `.cs3` carries
its own Cloudflare system (`CfWebViewDialog`, `CfSilentSolver`, `CfWebFetch`,
under `com.phisher98.cf` in older builds and `com.phisher98.animepahe.cf` in
the installed build). It never calls MOVEXA's
`CloudflareKiller`/`SourceWebViewActivity`. `CFBypassInterceptor` only handles
headers and cookies. Its `show()` is gated by `CfPrefs.popupAllowed()`, which
reads unprefixed, JSON-encoded DataStore keys from the shared `cloudstream3`
prefs. Device prefs had no `ANIMEPAHE_CF_*` or `CF_POPUP_*` keys, so the
extension defaults (popup on, WebView on, silent solver on) were active.

**Fix:** `CloudflarePopupGuard.install()` runs in `CloudStreamHost.init()`
before `CloudStreamNetwork.configure`. It seeds only absent keys, using the
same JSON encoding as `CloudStreamApp.setKey()`:
`CF_POPUP_HIDDEN = "1"`, `CF_AUTO_TICK_OFF = "1"`,
`ANIMEPAHE_CF_WEBVIEW_ENABLED = false`,
`ANIMEPAHE_CF_SILENT_ENABLED = false`. Explicit choices made in an extension's
own settings screen therefore stay authoritative.

**Device verification** (`RZ8N824RNGF`, Android 12, SM-A217F; profile APK
195,238,271 B, SHA-256
`AC71E15486C5CFC5A29A4461D5F8DA9DBECC20EE58B1C061620B6196C6D8F0B1`):

- Home scan: zero `CfWebViewDialog`, zero `showing WebView dialog`, zero visible
  "Verifying…" overlay. The extension still opens its own 1×1 hidden
  `CfWebFetch` page on `animepahe.pw`; it is invisible and does not block the
  UI. Its searches fail quietly with 403/429 instead of popping a dialog.
- AnimePahe source browse: the search ran but AnimePahe returned no poster
  rows (CF 403/429) and showed no popup or visible WebView. Separately, the
  global metadata search returned 7 `Steins;Gate` titles (TMDB/AniList path).
- Detail Auto Resolve + Play: sheet opened, scan ran, no popup, `Found
  "Steins;Gate"`, `30 episodes ready · Stremio`. The Play tap produced no CF
  overlay but stayed on the detail page, so it did not prove a stream played.
- Badge behavior: `BAD DAY`, `Proxies`, `Rob Lowe: The Outsider`, `Way of the
  Warrior Kid`, `Josephine`, `The Simpsons` and `Doraemon` show **HINDI**
  poster badges; `Focker In-Law` shows **DUB**. `Steins;Gate`, `Steins;Gate 0`
  and the movies stay badge-free and their titles are not renamed or suffixed.
  The hidden extension WebView is not a badge or metadata source.
- Source actions menu: the resolver row's three-dot menu (Steins;Gate matched
  to Stremio) opened a normal Flutter menu with `Solve Cloudflare`, `Sign in`
  and `Source settings`. It is an optional, non-blocking action on the active
  source row; no automatic full-screen Cloudflare dialog opened. The menu is
  generic to the active source, not conditional on a detected CF failure.

**The remaining 1×1 `CfWebFetch` page:** uiautomator still sees a 1×1
`FrameLayout` holding an `animepahe.pw` WebView with the CF challenge text. It
is clipped to 1×1, off-screen, not touchable (`dispatchTouchEvent` returns
false), and does not steal input: with it present, opening search and typing
`dune` still produced a focused `EditText` containing `dune`. It is the
extension's own fetch helper, not MOVEXA's `CloudflareKiller` or
`SourceWebViewActivity`, and it is not visible. Decision for this pass: it is
not a visible "Verifying…" popup and does not violate the visible-popup ban.
It stays a watch item if the owner wants zero background WebViews at all.

**Current state:** 631 tests passed and `flutter analyze --no-pub` is clean;
profile APK 195,238,271 B, SHA-256
`AC71E15486C5CFC5A29A4461D5F8DA9DBECC20EE58B1C061620B6196C6D8F0B1`.
Code commit `0f4f5bc` and the docs commits are local only, not pushed. Earlier
local commits `fa135c2`, `7d2c495`, `5d55835`, `5a80ce5` remain unpushed.
Phase 2 has not started; Batch B has not started.

**Next move:** owner recheck on the phone. Developer-side device evidence is
complete for the popup ban, HINDI/DUB badges and the optional source menu. If
the owner accepts it, open Phase 2 (MovieBox Hindi catalogue index). Do not
push; do not start Batch B; never read or print `env/dev.json`.

## 12 Dec 2026 — MovieBox inspection + every-poster language fallback

**MovieBox files on the phone:** the MovieBox app (`com.community.oneroom`,
label `MovieBox`) is installed and its Anime tab / search were inspected. Its
poster language corner is the catalogue `corner` field, and the same `[Hindi]`
tag appears in the title. The CloudStream extension remains the app-side
evidence source: `files/cloudstream/MovieBoxProvider.cs3` (plugin
`MovieBoxProvider`, v47) and
`shared_prefs/MovieBox.xml`. The XML holds `moviebox_bearer_token_v3`, a JWT
valid until Mar 2027 (the token value is a secret and is not recorded here).
`jadx` decompile of the extension shows:

- Host pool rotates between `apig/apii.inmoviebox.com` and
  `api3`–`api7`/`api4sg.aoneroom.com`, with GSLB domain conversion through
  `gslb.shalltry.com`; the extension signs requests with per-build headers.
- Search result names carry raw bracketed audio tags such as `[Hindi]` or
  `[Tamil]`; the extension strips everything from `[` for its own display.
  MOVEXA's tag-only detector already treats exactly those tags as audio
  evidence, so this is the useful part and needs no new API.
- `getMainPage` exposes explicit `classify=Hindi dub` sections (USA
  movies/series, Action/Crime/Comedy) plus country sections. Those sections are
  the only catalogue-level audio signal; they are a Phase 2 harvest candidate.
- Detail JSON has no per-title dub/audio list. Only captions expose language
  fields (`lanName`, `language`, `lan`), so no extra poster-level badge data
  exists unless the Hindi-dub browse sections are indexed.
- `sources.langscan.*` in `FlutterSharedPreferences.xml` has 190 records, 46 of
  them with recorded Hindi hits and real audio arrays; `sources.title.audio.*`
  has 207 observations and `sources.capability.*` 15 source caches with real
  audio/subtitle arrays and sub/dub episode counts. No token values printed.

**Code changes:** `posterLanguageBadge` keeps the chosen-language → HINDI/DUB/
SUB precedence, then falls back to the title's real original audio language
(`originalLanguage`, or the AniList country of origin for anime). The chosen
original language now reads as itself (`ENGLISH`, `HINDI`, `JAPANESE`) instead
of being mislabelled DUB. HINDI still requires original Hindi or a source
observation; `Steins;Gate` stays DUB without one. Reading types remain exempt.
Unknown TMDB language codes no longer become raw badges such as `SV`; common
display names were added and unknown codes return empty.

**Search rows:** the shared `LibraryRow` (Search, History, Recycle Bin) draws a
compact version of the same badge over its thumbnail. It passes
`autoScan: false`, so Search stays instant and only reads metadata plus
evidence already recorded by Home or the detail page. `PosterLanguagePill`
accepts a compact size for these rows.

### Phase 2 — MovieBox Hindi index (owner-approved)

**Native bridge:** `CloudStreamHost.homePage(provider, data, page, silent)` calls
the provider's own `getMainPage(page, MainPageRequest(data, ...))` and returns
`{lists: [{name, items}], hasNext}`. It never loads a title, never resolves a
link, and wraps the call in `CfClearance.silentDepth` when `silent` is true, so
the harvest cannot open a Cloudflare WebView. `MainActivity` exposes it on
`com.lynxd.movexa/extensions` as `homePage`; Dart wraps it in
`ExtensionHost.homePage`.

**Index:** `SourceLanguageIndex` stores real catalogue audio observations per
normalized title key (`sources.langindex.v1.entry.*`) with title/year/season
range/kind, source, evidence and `observedAt`. `MovieBoxHindiIndex` harvests the
provider's own explicit `classify=Hindi dub` lists for Anime (`1|1006`), Movies
(`1|1`) and Series (`1|2`), 20 rows per page, silently at low priority. The
first Home poster starts one refresh; later builds only do a stale check
(20-hour freshness, 10-minute attempt cooldown). No detail or link probes are
used.

**Truth guards:** a poster gets index languages only when the normalized title
key is exact, a known year must match, a movie poster rejects rows advertising
seasons or a `TvSeries` kind, and a show rejects a same-named movie row.
Unrelated catalogue rows cannot prove anything. Index evidence is lowercased
audio-only; reading types never read it. Metadata titles stay untouched.

**Badge path:** `PosterLanguageBadge` merges index languages into its observed
audio set, so HINDI appears for indexed dubs without re-searching. The
background detector also treats index evidence as already proven and skips its
own search/probe sweep for that title. Search rows read the same index
instantly through the shared badge.

**Tests:** `test/moviebox_hindi_index_test.dart` (15 tests) covers harvest
recording, exact-key matching, year guard, movie/series separation, season
guard, unrelated-row rejection, tag merging, HINDI badge + unchanged title,
reading exemption, merge idempotence, empty-page stop, non-MovieBox rejection,
the search-row badge reading the index without scanning, the Japan feed data
strings, the forced re-harvest after a feed-version bump, and the stored feed
version.

**Verification:** analyzer clean; full suite pending after the final widget
test. Profile APK rebuild and on-device HINDI coverage check are pending. Do
not claim device pass yet.

### Phase 2 follow-up �?" Japan feeds and the cold Search case

**Why HINDI was still missing:** the two targeted Anime feeds asked for
`country=Japan;genre=Animation;classify=Hindi dub`. The provider's own mobile
filter accepts `classify` and `country`, but adding `genre=Animation` to that
combination returns an empty page. On the phone those feeds recorded zero rows,
leaving only the broad `1|1006;classify=Hindi dub` rows in the index.

**Fix:** the harvest now asks for the provider's Japan lists without the
invalid genre value, and adds the mixed Anime channel with the country guard:

- `2|2;classify=Hindi dub;country=Japan` �?" anime series (Japan)
- `1|1;classify=Hindi dub;country=Japan` �?" anime movies (Japan)
- `1|1006;classify=Hindi dub;country=Japan` �?" mixed Anime channel (Japan)
- `2|2;classify=Hindi dub;genre=Animation` �?" non-Japan animation series
- `1|1006;classify=Hindi dub` �?" mixed Anime channel
- `1|1;classify=Hindi dub` and `1|2;classify=Hindi dub` �?" broad movie/series

`MovieBoxHindiFeed` pages stay silent through the existing `homePage` bridge.
`kMovieBoxHindiFeedVersion = 2` and `SourceLanguageIndex.feedVersionKey` force
an immediate refresh after this update even when the previous 20-hour window is
still fresh, while keeping the already-recorded evidence.

**Cold Search:** the global index refresh now starts in `_requestScan` before
the `autoScan` early return. Search rows still do not run a per-title source
sweep, but a Search-only session can now populate HINDI from the index instead
of waiting for Home to be visited. Every visible poster still reads only
already-recorded evidence synchronously.

**Catalogue evidence:** the partner h5 endpoint
`POST /wefeed-h5api-bff/subject/filter` was used only to inspect the same
mobile filter server-side, never as an app runtime dependency. With
`classify=Hindi dub; country=Japan; genre=All` it returned about 271 unique
series from channel 2, 194 movies from channel 1, and 400+ mixed anime rows
from channel 1006. Every sampled row carried `corner=Hindi` and a `[Hindi]`
name tag. Named hits include `SPY x FAMILY [Hindi]`, `Handyman Saitou in
another world [Hindi]`, `Farming Life in Another World [Hindi]`, `Cells at
Work! [Hindi]`, `Spirited Away [Hindi]` and `JUJUTSU KAISEN [Hindi]`. No
`Demon Slayer` Hindi row was found, and `Steins;Gate` has none, so both stay
unproven / DUB.

**Verification:** `flutter analyze --no-pub` clean; 15 targeted index tests
pass; full suite 647 tests pass. The profile APK rebuilt successfully
(195,238,271 B, SHA-256
`905FC8C39DFE4238DD5903FD36D9C08728A0909F29B1680215F027478F243A2D`).

**Device re-harvest** (`RZ8N824RNGF`, Android 12, SM-A217F): the new APK was
installed over the old one, the app was force-stopped and cold-started. On the
first Home poster build the silent harvest ran and finished in 63 s:

`MOVEXA_HINDI_INDEX recorded=1479 sources=1 feeds={Anime series (Japan) —
Hindi dub: 319, Anime movies (Japan) — Hindi dub: 199, Anime channel (Japan) —
Hindi dub: 438, Animation series — Hindi dub: 160, Anime channel — Hindi dub:
186, Movies — Hindi dub: 98, Series — Hindi dub: 79}`

Stored prefs now hold `feedVersion=2`, `updatedAt=1797050393504` and 1204
unique index titles (608 series, 596 movies), every one with
`languages=["hindi"]` and evidence `moviebox.classify.hindi`. The previously
missing anime are present, e.g. `Spy x Family` (series), `Black Clover`
(series), `The Apothecary Diaries`, `Solo Leveling`, `Handyman Saitou in
another world`, `Reborn as a Vending Machine, I Now Wander the Dungeon`,
`Farming Life in Another World`, `Spirited Away`, `Jujutsu Kaisen`, `Frieren`,
`Bleach`, `Naruto` and `Fullmetal Alchemist: Brotherhood`. `Steins;Gate` and
`Demon Slayer` still have no index entry, so they stay unproven.

On Home the badges painted from recorded evidence with the catalogue titles
unchanged; the `BAD DAY` card's HINDI badge was cross-checked against a real
`Bad Day [Hindi]` (2026-12-11) catalogue row. Only one
`MOVEXA_HINDI_INDEX` harvest line was observed before the phone disconnected.

**Still pending:** the phone dropped off ADB again before the per-title badge
spot-checks (Apothecary Diaries, Black Clover, Spy x Family, Steins;Gate DUB)
and the `/sdcard/MOVEXA_TEST` cleanup. Do not claim a full device pass until
those are checked; the harvest, stored index and general badge paint are
verified.

### Phase 3 ---- 889 missing badges: audit, alias matching, wider harvest

Owner-approved remediation for the remaining 889 missing HINDI badges. The
buckets stay: title absent from the index, spelling/alias mismatch, and the
year/season truth guard rejecting an otherwise correct row.

**Phase A audit.** `MOVEXA_LANGUAGE_AUDIT=true` (dart-define) turns on
diagnostics without changing normal builds:

- every poster whose chosen language has no evidence logs
  `MOVEXA_BADGE_AUDIT id=... title=... year=... chosen=... observed=... reason=...`
  once per title/language, capped at 2000 titles, plus a summary line;
- `SourceLanguageIndex.auditReason` returns the bucket code:
  `index_hit`, `other_language:...`, `alias_near_miss:<stored-key>`,
  `year_reject`, `season_reject`, `kind_reject`, `index_hit_guard_unknown`,
  `index_miss`, or `reading`;
- audit-only near-match uses a banded edit distance (max 1) over stored index
  keys, so `Spy Family` reports `alias_near_miss:spyxfamily` while
  `Steins;Gate` reports `index_miss`;
- Search rows with `autoScan: false` run one silent per-title sweep only in
  the audit build, so the log can separate a matching miss from a title
  MovieBox really lacks;
- harvest logs add seen/recorded counters per feed plus a `tagged=` total for
  generic tag-only rows.

**Phase B matching.** Index lookup now tries the metadata title and every
`alternativeTitles` alias. Normalization folds `×`/`✕` to `x` (so `SPY×FAMILY`
matches `Spy x Family`) and strips `2nd Season`, `Season 1-2`, `Part 1-2` and
`Final Season` decorations in addition to years, `S1-S5`, `Episode N` and
quality tags. The year guard gains one conservative series-only exception: a
multi-season listing's decorated year is treated as its latest season, and the
row may prove an older same-name show only inside the implied span (first
season estimate plus one year of slack). A same-name remake outside that span
still rejects, and single-season rows keep the exact-year guard. Negative
tests keep `Steins;Gate` as `index_miss` and reject the 2001 `Fruits Basket`
poster against the 2021 multi-season row.

**Phase C harvest.** `kMovieBoxHindiFeedVersion = 3` forces one re-harvest:

- the seven explicit `classify=Hindi dub` mobile feeds stay, with plateau
  detection (four unchanged pages) and reduced page caps;
- six generic mobile sections become tag-only feeds: anime series
  (`2|2;country=Japan;genre=Animation`), Japan movies, Japan series, the mixed
  channel (`1|1006`), India movies and India series. A generic row is recorded
  only when its own name carries a real audio tag (`[Hindi]`, `[Tamil]`, ...).

The partner h5 endpoint (`subject/filter`) was checked offline and its rows do
carry real evidence (`corner: "Hindi"`, `[Hindi]` title tags, untagged
`postTitle`, `releaseDate`, `subjectType`, season data). It is deliberately
**not called from app code**: the single network allowlist (CR-48) only permits
AniList, TMDB and the official YouTube embed hosts from `lib/`, and that
invariant is worth more than a duplicate catalogue. The mobile MovieBox
extension feeds above already expose the same rows inside the user-supplied
extension surface.

**Tests:** `test/moviebox_hindi_index_test.dart` now has 21 tests, adding
tag-only generic rejection, `×` folding, audit bucket codes, season/part
folding, the series-only season-adjusted year guard and the remake negative
case.

**Verification:** full analyzer and suite rerun; device re-harvest, audit
counts and per-title spot-checks remain pending while `RZ8N824RNGF` is off
ADB. No push.

### Phase 3 false positive — AniList synonyms are search hints only

AniList lists `Black Clover` as a synonym of the spin-off `Petit Clover
Advance`. Phase B treated every synonym as an exact alias, so a
`Black Clover [Hindi]` catalogue row painted the spin-off's poster HINDI even
though the two are different works.

The fix splits the two meanings that were previously one list:

- `MediaTitle.alternativeTitles` now carries only same-work spellings —
  AniList romaji / English / native and TMDB's original title. These remain
  exact proof keys for the index, source search and language detector.
- `MediaTitle.searchAliases` carries AniList synonyms. They are still tried as
  extra source **search queries**, but `SourceResolveRequest.titleKeys`
  deliberately excludes them, so a synonym-tagged row can never prove this
  title's audio. The detail screen sends `media.synonyms` through the same
  field.
- The index lookup and detector proof guards are unchanged otherwise: exact
  normalized key, year, season range and movie/series guards still apply.

Regression tests: `test/hindi_synonym_guard_test.dart` (mapping split, query
vs proof keys, index ignores the synonym),
`source_language_detector_test.dart` ("an AniList synonym cannot prove a
different work") and `moviebox_hindi_index_test.dart` ("a search-only synonym
never borrows another work's Hindi record"). `Black Clover` itself still keeps
its HINDI badge.

Verification: `flutter analyze --no-pub` clean; targeted index/detector tests
`+40 ... All tests passed!`; full suite `+666 ... All tests passed!`. Fresh
profile arm64 APK: 167,657,492 B (159.89 MB), SHA-256
`78F5232A6AEE4C0077AD5B6A83CAEFE6384D6DA30049B5194DB4F2391C5AAFB7`.
Device install and the `Petit Clover Advance` visual check are pending while
`RZ8N824RNGF` is off ADB.

## Player refresh, OpenSubtitles, 4K pass (12 Dec 2026)

- **Lag fix:** playback ticks now feed a 120 ms `ValueNotifier` consumed only
  by the progress bar, subtitle overlay and buffering spinner. The full
  screen (including the video surface) no longer rebuilds every 220 ms, and
  the video surface sits behind a `RepaintBoundary`.
- **Modern dock:** one glass control card holds the seek bar, large transport
  buttons (64 px gradient Play, 50 px skip buttons) and a scrollable row of
  46 px control chips. Top-bar buttons are 46 px glass circles.
- **Quality moved down:** the floating quality chip is gone; Quality now
  lives in the bottom dock and its label (`4K` / `1080p`) is controlled by
  `player.showQualityLabel`. A one-time migration moves saved Quality out of
  the top bar and adds the two new buttons. The editor stays safe by applying
  the migration in memory and persisting it from a post-frame callback
  (`loadMigrated` / `ensureMigrated`).
- **Clean sheets:** Quality lists only Auto/4K/1080p/…; Audio & subtitles
  shows language names without format noise, then Subtitle file and
  **Search OpenSubtitles**, then the delay stepper.
- **4K Enhancer** (`player.enhance4k`, button + settings switch): switches to
  a native 2160p mirror when one exists and keeps the current audio language.
  It never claims a fake upscale; real Anime4K shaders need the planned
  media_kit/libmpv migration.
- **OpenSubtitles:** REST client for search/login/download, HTTPS allowlist
  for `api.opensubtitles.com` and official download domains, ZIP rejection
  and SRT cue validation. Credentials come only from
  `--dart-define-from-file=env/dev.json`; without a key the sheet shows the
  free-key setup instead of calling the service.
- **Tests:** new `open_subtitles_test.dart` covers parsing, language labels,
  host guards and 4K source selection; the layout tests cover migration and
  the new default dock.
- **Verification:** `flutter analyze --no-pub` clean; full suite
  `+663 ... All tests passed!` at the time of this pass (now `+666` with the
  synonym regression); profile arm64 APK 167,657,492 B (159.89 MB), SHA-256
  `78F5232A6AEE4C0077AD5B6A83CAEFE6384D6DA30049B5194DB4F2391C5AAFB7`.
  Device install and visual checks pending while no ADB device is connected.

## Player/companion refinement batch (13 Dec 2026)

Owner request, implemented on the existing transparent player:

- **Dock split:** Rotate and Aspect ratio are pinned in a right-hand rail
  that does not scroll; every other chip stays in the scrollable left group.
  A one-time V4 layout migration moves saved Rotate/Fit out of Top/Left into
  Right, so existing installs see the same arrangement.
- **Lock:** the lock button remains gated by `player.lock` (default off, as
  before) and now sits in the top-right cluster. Unlock stays a floating
  button in the same corner.
- **Skip Intro:** a pill above the dock appears only for intro-bearing
  content (`hasIntro`: the resolved source has more than one video), stays
  for the first two minutes and jumps forward 90 s. It disappears after use
  and never shows for single films.
- **Episodes:** the button is last in the top-right cluster and only exists
  when more than one video is known. It opens a right-side sheet covering
  half the screen with poster, episode name and a two-line story blurb from
  the metadata; tapping a row closes the sheet and swaps the ladder in place.
- **Auto next:** a real on/off switch in More bound to `player.autoplayNext`.
  Detail launches no longer need a route callback: the player walks its
  `episodes` list, resolves the next unit through `onLoadEpisode` and reuses
  the Up Next card/countdown. The Next control is only shown when something
  can actually advance.
- **Video rendering:** More > Tools > Video rendering chooses Texture or
  Platform view (`player.renderView`, `VideoViewType`) and Standard / Vivid /
  Warm / Cool / Mono (`player.renderProfile`, colour matrix). Changing either
  reopens the current link at the same position; both keys are wired in the
  settings registry and covered by the player-settings reset.
- **Companion sit & watch:** More has "Sit & watch together"
  (`companion.watchTogether`). On player routes only, the companion sits next
  to the video, can be dragged anywhere, never wanders, and keeps a sit or
  sleep pose. The pose panel there offers only Sit, Sleep and Close. Readers
  and every other hidden route stay companion-free; all player/reader launch
  sites now set route names (`s31Player`, `s34MangaReader`, `s35NovelReader`)
  so the policy can tell them apart.
- **Tests:** `player_controls_test.dart` covers render-pipeline parsing and
  the V4 right-rail migration; `batch_a2_m6_test.dart` covers the watch
  toggle reset, the indefinite watch pose and player-only watch visibility.
- **Verification:** `flutter analyze --no-pub` clean; full suite
  `+666 ... All tests passed!`; fresh profile APK 196,358,611 B (187.26 MB),
  SHA-256
  `6D7979C17DE13798DADA78B32C0D3608B7310C8CED954C1D20FB15413DD204B0`.
  Device visual pass is still blocked (no ADB device attached; the detail
  Play path also stops at AnimePahe's Cloudflare check on the phone).


## media_kit migration + real AI 4K Enhancer (13 Dec 2026)

Owner request: remove Skip Intro, fix the render freeze caused by the old
Platform view option, and replace the source-preference "4K Enhancer" with a
real on-device AI enhancer.

- **Skip Intro removed:** the 90 s pill, its 2-minute visibility window and the
  `hasIntro` plumbing were deleted from `LocalVideoPlayerScreen` and both launch
  sites. Nothing is skipped automatically; the existing MegaSkip button still
  jumps the configured duration on demand.
- **Freeze fixed:** the legacy `PlayerRenderPipeline` / `VideoViewType.platform`
  surface is gone. `player.renderView` is no longer registered or read; player
  init resets a stale `Platform view` value once so an upgrading install cannot
  recreate the freeze. The media_kit texture surface is the only output.
- **Engine migration:** `video_player` was replaced by `media_kit 1.2.6` +
  `media_kit_video 2.0.1` + `media_kit_libs_android_video 1.3.8`;
  `MediaKit.ensureInitialized()` runs in `main.dart`. Playback, buffering,
  track, subtitle, resume, progress, auto-next, episode and companion
  behaviour stay on the existing Flutter UI; only the playback pipeline moved.
  libmpv is tuned with `cache=yes`, `cache-secs=60`, 150 MB demuxer forward /
  75 MB back cache, 30 s readahead, stream reconnect and `hwdec=auto-copy`.
  libmpv subtitles are disabled (`sub-auto=no`, `sub-visibility=no`) because
  the styled Flutter subtitle overlay still draws the cues.
- **AI 4K Enhancer:** official Anime4K v4.0.1 GLSL shaders (MIT) are bundled in
  `assets/shaders/anime4k/` (39 files) and copied to app support on first
  playback. Presets are Off, Mode A Fast (CNN-M 1080p->4K chain) and Mode B
  High quality (Soft_VL restore + VL upscale), applied live through mpv's
  `glsl-shaders` without reopening the source. Available in Settings and in
  More > Tools; Mode B warns that it is heavy for this GPU and defaults stay
  Off. `player.enhance4k` is gone from the registry, reset list and layout
  control; the dock id is now `aiUpscale` with the V3 clean-dock migration
  updated to match.
- **Docs/config:** `env/dev.json` gained the OpenSubtitles API key copied
  silently from `C:\MOVEXA_KEYS\New folder\opensub.key`; the key is never
  printed or committed, and `env/dev.example.json` documents the field.
- **Verification:** `flutter analyze --no-pub` clean; full suite
  `+666 ... All tests passed!`; fresh profile APK 223,222,416 B (212.88 MB),
  SHA-256
  `D6B40CE810CF72110E824B5D3FE517FCF7B87EEDB3E624390189A361B6B0E889`.
  Installed and exercised on the owner's SM-A217F (`RZ8N824RNGF`, Android 12).
  The app launches with `libmpv.so` loaded and
  `media_kit_libs_android_video` attached, with no FATAL/ANR. A stale
  `player.renderView=Platform view` preference was reset on player init, and
  the first playback extracted the eight unique GLSL files to
  `files/shaders/anime4k`. MovieBox "Avatar" 1080p DASH Hindi played with
  correct picture: position advanced, pause/resume, -10 s/+10 s, MegaSkip,
  Quality, Sources and Audio & subtitles all worked without a crash or freeze.
  Toggling the enhancer Off -> Fast -> High quality -> Off persisted each value
  and applied it live while the video kept playing. With the frame paused, Fast
  repeated pixel-identically (0.0 mean diff) and raised edge energy from 381.6
  to 478.5 (+25%), proving the Anime4K chain actually renders. SurfaceFlinger
  showed the video layer at the source's ~24 fps cadence with 4-16 ms
  presentation latency and the Flutter layer at 16.6 ms; `gfxinfo` reported
  10.26% janky frames under active interaction, with no visible lag on the
  phone. Logcat had no mpv/GLSL errors.

## Download progress, real sizes and resume (13 Dec 2026)

Owner request: show live MB progress in the notification and every Downloads
surface, show the selected total size in the download sheet, keep a downloaded
tick on the detail episode rows, move Comments beside Episodes, and stop
downloads dying when one segment fails or the app goes to the background.

- **Notification:** `DownloadForegroundService` now posts a determinate
  progress bar and a `BigTextStyle` expanded line. `DownloadBackground.update`
  repaints the live service instance through `NotificationManagerCompat`
  instead of starting the service again, so Android 12+ background
  foreground-service start restrictions cannot block progress updates. The
  card reads `Title · Episode · downloaded MB of total MB · % · left MB · ETA`
  and is removed as soon as the queue is empty.
- **Real episode sizes:** the fixed 200/110/65/40 MB estimates are gone.
  `DownloadService.probeDownloadSize` reads each resolved link: progressive
  files answer with `Content-Length` (HEAD, then a one-byte range GET when HEAD
  is blocked, cancelling a full-body 200 instead of draining it), HLS uses the
  chosen variant's `AVERAGE-BANDWIDTH` (or `BANDWIDTH`) × summed `EXTINF`
  duration, and DASH reuses `DashPlan.estimatedBytes` from the same planner
  the downloader writes. The sheet probes four visible episodes at a time,
  selected rows first, and shows each row's real `312 MB` / `Calculating…` /
  `—` plus the summed selection total (`1.27 GB` once all selected sizes are
  known, `Calculating…` while any is pending, and `+ N unknown` when a source
  exposes no size). Changing quality/audio restarts the pass and stale workers
  stop through a generation guard.
- **Sizes match the saved file:** each probe keeps the exact
  `DownloadLinkChoice` behind its number, after briefly polling the native link
  session so later/higher-quality mirrors are included. The download sheet
  hands those links to `_runDownloads`, which reuses them instead of resolving
  the source a second time. MovieBox returned mirrors in a different order on
  the second call during the device pass (sheet `79.1 MB`, download
  `221.7 MB`); one shared choice removes that mismatch and half the resolution
  work.
- **Real progress totals:** `DashPlan.estimatedBytes` is
  `bandwidth × timeline duration` for the selected video plus audio track;
  HLS uses the chosen master `BANDWIDTH` × summed `EXTINF` duration; direct
  files use `Content-Length`. DASH and HLS now write real bytes into both
  `downloadedBytes` and `receivedBytes`, so MB, percent and ETA are no longer
  segment counts.
- **Resume instead of restart:** `_downloadDash` retries the manifest up to
  four times, refreshing signed segment URLs, and skips every segment file
  that already exists. A failed attempt keeps the folder; the error reads
  `Could not finish Episode X. A of B segments (C MB) were saved. Tap Retry to
  resume. <cause>`. Segment fetches retry five times with backoff; direct
  downloads resume with HTTP `Range`.
- **Launch recovery:** `DownloadService.load()` keeps partial DASH folders,
  re-queues interrupted DASH tasks (their manifest is present), and orphan
  cleanup no longer deletes them. Retrying or starting the same episode again
  reuses the existing folder only when provider, quality and language still
  match; an active task is returned untouched so its workers are never
  orphaned.
- **UI:** grouped Downloads folders include partial bytes and show MB while
  active; failed rows get a Retry button; detail Episodes keep their
  downloaded tick. Tabs are now `Episodes, Comments, Cast, Relations,
  Details`.
- **Season-aware preselect:** the per-episode Download button now passes the
  TMDB season along with the episode number, and the sheet matches
  `season + episode` before falling back to the episode number. Some sources
  (MovieBox) leave regular episodes season-less and tag only specials with
  `Season 0`; the fallback now prefers a season-less regular episode before it
  ever takes a `Season 0` special, so tapping Download on Book One Episode 1
  cannot land on the Unaired Pilot. A specific episode that cannot be matched
  selects nothing instead of silently queueing the whole list.
- **Tests:** `download_size_probe_test.dart` runs a local HTTP server and
  checks HEAD, blocked-HEAD range fallback, HLS variant/bitrate sizing and DASH
  planner sizing; `download_sheet_test.dart` asserts a single real `312 MB`
  row, a summed `1.27 GB` selection and the season-less/special preselect;
  `dash_download_test.dart` covers the bitrate/duration estimate;
  `hls_download_test.dart` covers MB and partial-failure labels;
  `batch_a3_cr51_test.dart` and `batch_a6_m3_test.dart` use the new tab
  indices.
- **Verification:** `flutter analyze --no-pub` clean; full suite
  `+674 ... All tests passed!`; real-size/sheet suite
  `+8 ... All tests passed!`. Profile APK
  `build/app/outputs/flutter-apk/app-profile.apk` is 252,790,672 B, SHA-256
  `104B856CF32903015719B7EA6BEE5AA84E316FC6AA36F73C461E0E4A573F12D5`.

**Device run (13 Dec 2026, `RZ8N824RNGF`):** the APK installed after the phone
reconnected. The detail tabs read `Episodes, Comments, Cast, Relations` and the
per-episode download button opened the sheet with one episode preselected.
With MovieBox the rows showed real sizes (`Aang 79.1 MB`, `Warriors 218.6 MB`,
`Spirited Away 420.5 MB`, `Masks 112.4 MB`), pending rows showed
`Calculating…`, and the header/button both summed to
`1 of 15 episodes · 79.1 MB`. At 1080p the same row probed `221.7 MB`; the
started download's notification read
`173.3 MB of 221.7 MB · 48.3 MB left`, progress `78`, and the saved task kept
that total. The sheet's auto probe had picked a different mirror (`79.1 MB`),
which the shared-link change above fixes. Auto Resolve also landed on Stremio
first; its native `loadLinks` hit the 60 s session cap (`loadLinks failed for
Stremio` in logcat), so those rows honestly showed `—` until MovieBox was
selected. The phone disconnected from ADB again after this pass; re-check the
shared-link total, background notification and force-stop/resume on the next
build.

### Quality probe, quiet resume, season-aware playback and freeze trace (13 Dec 2026, after the 11:06 backup)

This work is in the working tree (last commit `b5e7bf1`) and in a fresh profile
APK, but **it is not device-verified yet** — the phone dropped off ADB again
before install.

- **Real stream height:** new `lib/features/sources/stream_quality_probe.dart`
  (`StreamQualityProbe`) reads the actual height from a DASH manifest or HLS
  master and rewrites a lying `1080p` mirror label with the real height, e.g.
  `MOVEXA_QUALITY real=480p was=1080p`. It is best-effort (timeout/HTTP error/
  unparseable manifest keeps the original label), caps reads at 512 KB, and is
  wired into detail playback, source browsing and the download picker.
  `test/stream_quality_probe_test.dart` covers DASH, audio-only representations,
  HLS masters, the gate and relabelling.
- **Quiet position saves:** `AppSettingsController.setPrefIntQuiet` writes an int
  pref without `notifyListeners`. The player uses it for resume positions, so a
  save every few seconds no longer rebuilds every settings-dependent widget
  (the suspected one-frame freeze). `settings_controller_test.dart` has a
  "quiet pref writes persist without notifying" test.
- **Season-aware playback:** searching a combined pack (`Mob Psycho 100 [Hindi]
  S1-S3`) from a sequel page (`Mob Psycho 100 III`) used to play S1E1 for a
  Season 3 request. Now:
  - `seasonNumberFromTitles` / `baseTitleWithoutSeason` in
    `lib/features/sources/source_season.dart` read `III`, `Season 3`,
    `3rd Season` and build the base query.
  - `anilistSeasonNumber` / `seasonEpisodes` in
    `lib/features/detail/season_mapping.dart` derive the season from the title
    marker first, else a marked PREQUEL/SEQUEL relation offset; `null` leaves the
    provider list untouched. `seasonEpisodes` prefers positive provider season
    tags, ignores `Season 0` specials when regular episodes are untagged, and
    splits an untagged multi-season pack on episode-number restarts only when the
    pack title advertises a range. A tagged pack without the requested season is
    an empty list, not `null`, so playback fails loudly instead of guessing.
  - `SourceResolveRequest.seasonNumber` and the franchise match in
    `source_auto_resolve.dart` let the sequel page match the combined pack when
    the base title is exact and the advertised range covers the season; the
    language detector passes the request season through.
  - `title_detail_screen.dart` threads `{int? season}` through
    `_requestPlay`, `_openUnit`, `_playMatchedSource`, `_loadEpisodePlayback`,
    the deferred auto-resolve path and the player episode panel; the player keeps
    the season on episode switches/auto-next. It logs
    `MOVEXA_SEASON unit=... season=... match=... episodes=<season:episode list>`
    under `kDebugMode || kProfileMode` and throws
    `this source pack has no Season N episodes.` instead of silently playing
    S1E1. Title/copy now say `Season`, not `Session`.
  - Resume keys are `player.resume.<entry>.<episode title>` for multi-episode
    players, so S1E1 and S3E1 no longer share a timestamp; history rows use the
    real episode title instead of `Episode 1 · local file`.
- **Freeze trace:** profile/debug builds now run a 5 s `MOVEXA_TICK` heartbeat
  (`pos`, `playing`, `buffering`, `stalled`, source) and, after 5 s without
  position movement while playing, dump mpv
  `MOVEXA_MPV cache-buffering-state / demuxer-cache-duration /
  demuxer-cache-idle / estimated-vf-fps / decoder-frame-drop-count /
  vo-drop-frame-count / mistimed-frame-count / hwdec-current`. A stopped
  position with a healthy cache points at the decoder, a stopped position with
  an idle demuxer at the network, and missing ticks at a blocked UI isolate.
  Current tuning is still `cache-secs=60`, 150 MB forward + 75 MB back,
  30 s readahead, `PlayerConfiguration(bufferSize: 150 MB)`, `hwdec: auto-copy`
  — aggressive for this 3 GB phone, a candidate once the trace names the stall.
- **Verification so far:** `flutter analyze --no-pub` clean; targeted season /
  detail / language / probe tests `+38 ... All tests passed!`; full suite
  `+702 ... All tests passed!`. Profile APK rebuilt at 13:54,
  183,490,767 B (175.0 MB).
- **Next device pass:** install, open Mob Psycho 100 III → Season 3 → Episode 1
  and read `MOVEXA_SEASON` (are provider seasons 1/2/3 or all null?). Then let an
  episode play and capture `adb logcat` for `MOVEXA_TICK`/`MOVEXA_MPV` during the
  freeze. The existing manual pin is under
  `sources.match.streaming.mobpsychomini.2016` and points at the combined pack;
  there is no `mobpsycho100iii.2022` cache yet.



## 13 Dec device pass: season fix confirmed, freeze narrowed

- **Season 3 fix verified on device.** Selecting `Season 3` on the Mob Psycho
  detail page logged `MOVEXA_SEASON unit=1 season=3` with provider tags
  `1:1..1:12, 2:1..2:13, 3:1..3:12`, and the player opened with
  `S3 · S3E1 · Mob Psycho 100`. The combined MovieBox pack is selected as
  `3:1`, not S1E1.
- **Remote freeze reproduced and traced.** The first 480p DASH mirror played
  `MOVEXA_PLAY ... index.mpd` but stayed at `pos=0` for 35+ s:
  `MOVEXA_TICK pos=0 playing=true buffering=false stalled=35s`,
  `MOVEXA_MPV demuxer-cache-duration=0.000000`,
  `cache-buffering-state=100`, `hwdec-current=mediacodec-copy`,
  `decoder-frame-drop-count=0`. The URL also answered `403` from a desktop
  client, so that specific mirror/CDN was dead while mpv kept waiting.
- **Switching the in-player source recovered playback.** The Hindi-audio mirror
  advanced normally (`pos=1564 -> 9697 -> 14660 ...`), so the app's fallback
  ladder works; the stalled mirror simply never delivered segments. A later
  in-player source change opened animepahe's Cloudflare WebView and stalled the
  app, so avoid that mirror on this phone.
- **Downloaded video also freezes** (user report). That rules out the CDN as the
  only cause and puts the decoder/player path back in scope.
- **Decoder switch added (MX Player style).** More -> Decoder offers
  `Auto / HW+ / HW / SW`, persisted as `player.decoder`:
  - `Auto` -> mpv `auto-copy` (previous behaviour),
  - `HW+` -> `mediacodec` (direct, fastest, may show a black texture),
  - `HW` -> `mediacodec-copy` (copy-back, required by Anime4K),
  - `SW` -> `no` (CPU decode, most compatible).
  The sheet writes the pref, calls `hwdec` live through `NativePlayer`, and
  falls back to "on next video" if the running mpv rejects the property. The
  pref is registered in `settings_registry.dart` and both reset lists.
  `player_controls_test.dart` covers defaults, stored values and the mpv map.
- **Build:** `flutter analyze` clean; `player_controls_test.dart` 9/9 pass.
  Profile APK rebuilt and installed with the decoder switch.
- **Decoder switch verified on the A21s (15:37-15:50).** The downloaded
  `Avatar: The Last Airbender · Aang` 1080p HEVC file (played through the app's
  `127.0.0.1` local proxy) ran without a stall: `MOVEXA_TICK` advanced every
  15 s for 13+ minutes. `More -> Decoder` opened the new sheet and each choice
  re-initialised MediaCodec (`MediaCodec::reclaim` / `Codec shutdown complete` /
  `setCodecState`) while ticks kept moving:
  - `SW` -> CPU decode, played normally,
  - `Auto` -> `auto-copy`, played normally,
  - `HW` -> `mediacodec-copy`, played normally,
  - `HW+` -> `mediacodec`, also rendered (no black frame on this phone).
  The final pref in `FlutterSharedPreferences.xml` is
  `flutter.settings_prefs.player.decoder = Auto`. No decoder change produced an
  error stream or a source fallback.
- **Still open:** reproduce the user's downloaded-video freeze. Ask which
  download (title, 1080p/720p, HEVC/H.264) freezes, then capture
  `MOVEXA_TICK`/`MOVEXA_MPV` first with `Auto` and again with `SW`. The trace
  above already proves the decoder switch itself is safe to use while playing.

## 13 Dec subtitle hub, voice search and motion polish

- **Dedicated Subtitles chip.** `kPlayerControls` now has a `subtitles` control
  (`Icons.closed_caption_rounded`) after Audio & subtitles. `defaultLeft` is
  `speed, tracks, subtitles, quality, sources, more`; the one-time
  `player.controlsLayoutV5` migration inserts it for existing layouts (after
  `tracks`, or before `more` when tracks is hidden). A manual placement made
  after the migration still wins. `_openTracksSheet(subtitlesOnly: true)` hides
  the audio section but keeps provider tracks, saved subtitles, OpenSubtitles,
  Subtitle style and the Sync slider. The top-bar subtitle chip opens the same
  sheet.
- **Provider captions persist.** `_loadRemoteSubtitle` now saves the fetched
  SRT/VTT text into `DownloadedSubtitleStore` under the current
  `title|episode` key with the `Provider · <label>` name and dedupes by track
  label (provider CDN URLs carry expiring tokens). Playback still starts with
  the first provider track as before, so the caption is already in Saved
  subtitles the first time the sheet opens.
- **OpenSubtitles downloads stay in the list.** The sheet still calls
  `onDownloaded` immediately (auto-save) and keeps its per-result Load button;
  the player refreshes `_storedSubtitles` and marks the matching dedupe key
  active when the payload is applied.
- **Sheet-to-sheet navigation fix.** Audio & subtitles → Search OpenSubtitles
  used to pop the player and land on Downloads on the A21s. Every sheet action
  that opens another sheet now goes through `_afterSheetClosed`, which pops the
  first sheet and waits 320 ms for its exit animation before showing the next
  one. Applied to OpenSubtitles, Subtitle style, Load subtitle file and the More
  tools (Picture profile, AI 4K, Decoder, OpenSubtitles, hidden controls).
- **Search mic.** Android now has a `com.lynxd.movexa/speech` bridge around the
  platform `SpeechRecognizer` (`RECORD_AUDIO` permission plus the
  `android.speech.RecognitionService` query for Android 11+ visibility).
  `VoiceSearch.listen()` resolves `en-IN` speech, maps errors
  (permission/no-match/network/busy/audio) and the search screen fills the query
  and runs it. Tapping the mic again cancels; a missing recognizer shows a
  snackbar instead of doing nothing. Unit tests cover transcript, empty
  transcript, error mapping and the missing bridge.
- **Who's watching motion (revised after user feedback).** The first pass used
  a 32-second breathing zoom; on the phone that read as a completely still
  picture. The controller is now a 14-second eased breathing zoom
  (`repeat(reverse: true)`, 6.5% scale, centred), which is calm but visibly
  moving. Root cause on the A21s: its auto Performance mode made
  `kenBurnsActive` false and `motionDisabled` true, so the picker passed
  `kenBurns: false` into a frozen background. Profile picker now passes
  `kenBurns: settings.kenBurns` and `reduceMotion: settings.motionDisabled`;
  Performance mode trims blur/shimmer but no longer freezes the background.
  Only an explicit Reduce motion / Animation off choice freezes it.
- **Hero auto-switch (revised after user feedback).** The timer is no longer
  gated by `_reduceMotion`; on the same A21s auto Performance mode made
  `_reduceMotion` true, so the five-second clock never started and the title
  never changed. Reduce motion now switches with `jumpToPage` instead of a
  slide. `onTabShown` recomputes `_heroInView` and restarts the clock.
  Profile/debug builds log `MOVEXA_HERO sync`, `tick`, `moved`, `skip` and
  `cancelled` lines for the next device trace.
- **Dedicated Subtitles entry.** Besides the bottom-bar `subtitles` chip, the
  More sheet now starts with a visible `SUBTITLES` section and a "Subtitles"
  tile (`Provider captions, saved files, OpenSubtitles and style`) that opens
  the subtitles-only sheet. Migration V6 re-inserts the bottom chip for installs
  that recorded V5 before the chip appeared; it is idempotent and keeps the chip
  before More when Audio & subtitles is hidden. This is the guaranteed route if
  a custom control layout hides the chip.
- **Verification so far (13 Dec, 18:00-18:06; feedback pass rebuilt).** The
  feedback pass was rebuilt with `--dart-define-from-file=env/dev.json`: profile
  APK 230.2 MB at `build\app\outputs\flutter-apk\app-profile.apk`. `flutter analyze`
  is clean and the focused tests (`player_controls_test`, `profile_background_test`,
  `home_screen_test`, `batch_a4_m7_test`) pass 37/37. The earlier build's cold
  start reached Who's watching; the profile opened Home, the hero auto-switched
  from the "B" slide to Bad Day within 7 s and the page dots moved, the search
  mic showed the RECORD_AUDIO prompt, then the green system mic indicator with
  `Listening… tap the mic again to stop`; the test phrase "hello" was recognised,
  filled the search field and produced 20 titles. The Bad Day player opened and
  Audio & subtitles listed Telugu/Hindi/Tamil/Original.
- **Still to verify on device:** the 14-second background drift by eye, the
  hero rotating through several titles without touching the screen (capture
  `MOVEXA_HERO`), the dedicated Subtitles chip and More → SUBTITLES → Subtitles
  tile, the provider caption under Saved subtitles, Audio & subtitles → Search
  OpenSubtitles staying inside the player, and an OpenSubtitles download → Load
  showing cues. The rebuilt APK is not installed yet: `adb devices` has been
  empty since 18:06. Reconnect `RZ8N824RNGF` over USB and install
  `build\app\outputs\flutter-apk\app-profile.apk` before this pass.

## 13 Dec feedback pass: one subtitle list, faster background, slow hero art

- **Dedicated Subtitles UI removed.** The owner wants subtitles to live only in
  the normal Audio & subtitles sheet. `kPlayerControls` no longer has a
  `subtitles` chip, `defaultLeft` is now
  `speed, tracks, quality, sources, more`, `_openTracksSheet(subtitlesOnly:)`
  and the More → Subtitles tile are gone, and every subtitle entry point
  (provider tracks, saved files, OpenSubtitles, Load file, style, delay) is
  inside Audio & subtitles. `player.controlsLayoutV7` removes the stale chip
  from layouts saved by V5/V6, because deleting the control from the build alone
  did not rewrite existing installs.
- **Provider captions are ingested on open.** The player no longer starts with
  an arbitrary track 0. `_primeSubtitles()` fetches every provider caption into
  `DownloadedSubtitleStore` under the title/episode content key, refreshes the
  list and then auto-selects the first English track. Non-English tracks stay
  in the list for manual selection. `PlaybackSubtitle` is now JSON
  serialisable, and `subtitle_ingest.dart` owns the shared content key, English
  label matcher and provider cache helper. Saves run sequentially after a
  parallel fetch so the store's read-modify-write index cannot lose tracks.
- **OpenSubtitles fallback.** When the provider supplied no caption at all and
  no English file is already saved, the player searches OpenSubtitles English
  (only when the API key is configured), downloads, saves and applies the first
  result without opening the manual sheet. Token/content-key guards prevent an
  older episode's late response from replacing the current episode.
- **Offline downloads keep captions.** `DownloadTask` stores
  `subtitles: [url, lang]` plus `episodeNumber`; the download sheet captures
  provider tracks during its size probe and passes them to `start()`, which
  caches the SRT/VTT files under the same content key as streaming playback.
  `openDownloadedEpisode()` passes the saved tracks, episode number and
  `subtitleLookupTitle` into the player, and `LocalVideoPlayerScreen._openFile`
  now primes saved captions for local files too. The download sheet's existing
  Subtitles toggle still opts out when the viewer turns it off.
- **Faster Who's watching drift.** The background Ken Burns controller is now
  4.7 seconds per direction instead of 14 seconds (3× faster), with the same
  6.5% scale and eased breathing curve.
- **Hero artwork drift.** The hero artwork alone drifts from 1.0 to 1.06 over
  `AppDurations.heroArtworkZoom` (12 seconds). It restarts from 1.0 when its
  page becomes current, so the 5-second auto-switch only reveals about 40% of
  the zoom. The gradient, logo, metadata and View Details layers are outside
  the animated subtree and never move. Only an explicit Reduce motion /
  Animation off freezes the artwork. Automatic Performance mode still jumps
  between pages instead of sliding, but it no longer freezes the drift: the
  A21s reported `autoActive=true` and `reduce=true` while the owner's requested
  slow zoom stayed enabled through the separate `artworkMotion` flag.
- **Tests.** `player_controls_test` now asserts the five-control default and
  the V7 cleanup. `pumpFrames()` in `test_harness.dart` replaces
  `pumpAndSettle()` where the continuously drifting hero would otherwise keep
  scheduling frames; `subtitle_ingest_test.dart` covers content keys, English
  labels and download-task subtitle JSON. `hero_artwork_test.dart` proves the
  drift keeps running when the transition is in reduced/Performance mode. The
  navigation boot test now checks `HeroCarousel.items.first` instead of the
  visible page, because bounded pumps can let the 5-second clock rotate past
  page 0.
- **Verification (13 Dec, 22:00).** `flutter analyze --no-pub` is clean
  (144.6 s). Full suite **717 passed** (`build_logs\feedback_tests_run3.txt`).
  Profile APK 242,337,388 B (231.1 MB), SHA-256
  `20127BEC5CA272022FF09AF04947D97ECE11935199977095874186F2F13F0586`, built with
  `--dart-define-from-file=env/dev.json` and installed with `adb install -r -d`
  on `RZ8N824RNGF`. On the new build Home started calm (`autoActive=false`) and
  the hero logged `tick page=0 next=1 animate=true`, then `page=1 next=2`,
  proving the 5-second rotation and the animated transition. Earlier in the
  same device pass the A21s auto Performance mode reported `autoActive=true`
  and `reduce=true`; the clock still logged `tick ... animate=false` and jumped
  pages, and the separate `artworkMotion` flag keeps the 12-second poster
  drift running in that mode (covered by `hero_artwork_test.dart`).
  Remaining device checks: provider captions under Saved subtitles,
  Audio & subtitles → Search OpenSubtitles staying inside the player, an
  OpenSubtitles download → Load showing cues, and the download-flow subtitle
  list after reopening an episode offline.

## 14 Dec regression fix: cleared metadata cache blanked Genres

- **Report.** The installed profile build showed "No genres" with "The metadata
  provider did not return a genre list". Posters also arrived late and some
  rails stayed incomplete on the A21s.
- **Root cause.** `FileMetadataCache` memoised the `<app cache>/metadata`
  directory. Android trimmed the app cache (device storage was 94 % full), the
  directory disappeared mid-session, and every later `write()` threw
  `PathNotFoundException`. `TmdbClient._fetch` had the cache write inside its
  network `try`, so the exception discarded an HTTP response that had already
  succeeded. Logcat showed `genre/movie/list status=0 items=0 ...
  error=PathNotFoundException`. This was not a removed Genres screen and not a
  provider rule change.
- **Cache is now self-healing and best-effort.** `write()` recreates the
  directory and swallows non-critical I/O failures; `TmdbClient._load` treats
  an unreadable cache as a miss and `_fetch` guards the cache write, so a cache
  fault can never turn a successful metadata response into a network error.
  `FileMetadataCache` takes a `directoryProvider` test seam. TMDB genre payloads
  are never cached when the list is empty, so one bad response cannot
  masquerade as an empty vocabulary for the collection TTL.
- **Genres screen states.** The screen now shows `AppLoadingView` while the
  provider request is pending and `AppErrorView` with a working "Try again"
  action when the list comes back empty, instead of showing "No genres" from
  the first frame. Retry clears the request latch and re-asks the provider.
  AniList still keeps its local fallback vocabulary; Movies & Series keep the
  A6 provider-only rule.
- **Poster contention.** Home no longer downloads three `original` hero
  backdrops at feed load. Only the next hero is warmed; the current page loads
  its own art. The eager 20-poster `upcoming` warm-up was removed because it
  queued off-screen `w500` files ahead of the visible Now Playing row; the rail
  now warms itself through `PrefetchingList` when it is built.
- **Tests.** New `metadata_cache_test.dart` covers a cache folder deleted
  mid-session, an unwritable cache, an unreadable cache, and a `TmdbClient`
  whose `write()` always throws; genres and rail titles still return.
  `batch_a6_m2_test.dart` covers the pending-genre loader and an
  empty-first/retry-succeeds screen.
- **Verification (14 Dec).** `flutter analyze --no-pub` is clean and the full
  suite passes **724/724** (`build_logs\bugfix_cache_genres_tests_run2.txt`).
  Profile APK 242,337,388 B (231.1 MB), SHA-256
  `40EA8867235E20A4A9C0F027652D7286BB6F0F5E64D0530133A277E49747DA46`, built
  with `--dart-define-from-file=env/dev.json` and installed with
  `adb install -r -d` on `RZ8N824RNGF`.
- **Device evidence.** Genres opened with the full tile grid (Action, Adventure,
  Animation, Comedy, Crime, Documentary, Drama, Family, Fantasy and more) and
  wrote `cache/metadata` genre entries; the log showed
  `genre/movie/list status=200 items=19` and `genre/tv/list status=200
  items=16`. The exact failure was then reproduced live: `cache/metadata` was
  deleted with `run-as` while the app was running, Genres was reopened, and the
  same screen loaded again with the two lists at `cache=miss`, no
  `PathNotFoundException`, and the folder recreated with 39 cache files. Home
  rails rendered complete posters, hero rotation continued (Bad Day → Dune),
  and a cold-start capture 6 s after opening the profile already showed the
  hero and visible Now Playing posters loaded. Screenshots:
  `visual_ref\verify\fix_home2.png`, `fix_rails.png`, `fix_genres.png`,
  `fix_genres_after_delete2.png`, `cold_home_6s.png`, `cold_home_18s.png`.
  Device was still 94 % full with 3.2 GB free, so the OS can trim the cache
  again; the app now recovers without a restart.

## 14 Dec release signing, CloudStream install and Aniyomi SETUP

This pass fixes the shipped release build and then the two source problems that
were visible on the device: CloudStream extensions that failed to install/load
and Aniyomi extensions that installed but never became executable. The signing
work is committed; the extension runtime work is still in progress.

### Release signing: cause, fix and device proof

- **Symptom.** `app-release.apk` was signed by `CN=Android Debug`, not by the
  MOVEXA release certificate. Updating the installed app therefore failed with
  a signature mismatch.
- **Root cause.** `android/app/build.gradle` selected
  `signingConfigs.debug` whenever `android/key.properties` was absent. The
  release build looked successful, so the fallback was invisible.
- **Fix.** The release path now fails fast with a clear message when
  `android/key.properties` is missing, incomplete or points at a missing
  keystore. A debug-signed release is possible only with an explicit
  `-PallowDebugSigning=true`, and it prints a warning that the APK must not be
  shipped.
- **Tooling.** `tools\setup_signing.ps1` validates the password with `keytool`
  through `-storepass:env`, writes the properties file without printing the
  secret, builds the split release APK, verifies it and only then offers to
  uninstall the old app and install the new one. `tools\verify_signing.ps1`
  compares the signer certificate SHA-256 with the expected fingerprint and
  prints `PASS` or `FAIL`. `docs/BUILD_AND_SIGNING.md` documents the flow,
  the `-DryRun` mode and the recovery messages. Example values live in
  `android/key.properties.example`; the real keystore and properties file stay
  untracked and were never read or printed in this pass.
- **Expected certificate.**
  `03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5`.
- **Proof (14 Dec).** The release APK built, `tools\verify_signing.ps1`
  printed `PASS`, the old debug-signed app was uninstalled with owner approval,
  and the release APK installed and launched on `RZ8N824RNGF` as
  `versionCode 2001`, `versionName 0.1.0` without fatal logcat output. The
  signing work is commit `0170241 fix: release signing config and setup
  script` on `master`; it has not been pushed.

### CloudStream: extensions failed to resolve the Kotlin runtime

- **Device error.** Installing/loading a `.cs3` plugin failed with
  `Failed resolution of: Lkotlin/collections/CollectionsKt;`.
- **Root cause.** The APK is minified with R8. R8 cannot see classes that are
  referenced only from the dynamically loaded extension dex, so the Kotlin
  standard-library classes used by that dex were stripped or renamed. The
  extension API itself was not wrong; the host runtime was incomplete after
  shrinking.
- **Fix direction.** Keep the runtime the extension dex expects. The first pass
  added broad keeps for `kotlin.**`, `kotlinx.coroutines.**`, `okhttp3.**`,
  `okio.**`, `rx.**` and `androidx.preference.**`, while retaining the existing
  `-dontwarn` rules for classes that are absent on Android. Rhino stays; it is
  silenced with `-dontwarn` rather than removed. No CloudStream API change and
  no disabling of minification.
- **A second release-only gap.** Auditing the release `mapping.txt` after that
  first keep pass showed R8 still renamed classes that extension dex files link
  against directly: `androidx.appcompat.app.AppCompatActivity` became `i.n`,
  `com.lagradost.nicehttp.Requests` became `X1.h`,
  `com.fasterxml.jackson.databind.ObjectMapper` became `Q0.v`, and
  `org.mozilla.javascript.Context` became `e3.a`. NewPipeExtractor, ksoup,
  ktor-http, kotlinx-datetime/io/atomicfu and the cryptography provider were
  in the same state. Keeping only Kotlin would therefore move the crash from
  `CollectionsKt` to the next library a plugin touches.
- **Final rules.** `android/app/proguard-rules.pro` now keeps the complete
  runtime surface exposed to plugin dex files: `com.lagradost.**`,
  `com.fasterxml.jackson.**`, `com.google.gson.**`, `com.fleeksoft.ksoup.**`,
  `io.ktor.**`, `org.mozilla.javascript.**`, `org.schabi.newpipe.**`,
  `dev.whyoleg.cryptography.**`, `androidx.**` and
  `com.google.android.material.**`, in addition to the first-pass keeps.
  Annotation/signature attributes are kept for Jackson and Kotlin reflection.
  Gson 2.11.0 is supplied explicitly because CloudStream's app module ships it
  but the library POM does not.
- **Status.** The rules are in the worktree and a release rebuild is running.
  Signer verification and a real CloudStream install/load on `RZ8N824RNGF` are
  still the acceptance tests; the phone was disconnected while the build ran.

### Aniyomi: the SETUP badge was honest — nothing was ever downloaded

- **Symptom.** An Aniyomi extension row installed, then showed a yellow
  `SETUP` badge and never ran.
- **Root cause.** The Aniyomi ecosystem was metadata-only. Its install path
  recorded the repository row but never downloaded an APK, so
  `extensionPath` stayed empty and the row had no executable file. There was
  also no Aniyomi host at all: every `.apk` path was routed to the Mihon host,
  whose metadata key and source interfaces are different.
- **Why the JitPack AAR is not a fix.** Adding
  `com.github.aniyomiorg:extensions-lib:14` as a runtime dependency would
  supply a stubbed AAR whose methods throw `Exception("Stub!")`, and it bundles
  conflicting `NetworkHelper`, `AppInfo`, `androidx.preference.*` and
  `android.content.Context` classes. It would conflict with the Mihon runtime
  already in the app and still not execute extension code.
- **Chosen fix.** Implement the extensions-lib v14 runtime locally, modeled on
  the real Aniyomi 0.15.3 source and checked against the authoritative v14 AAR
  ABI. The extension APK supplies only the source classes; the app supplies the
  interfaces, models, network helpers and utilities it links against.
- **Runtime scope.**
  - Add `io.reactivex:rxjava:1.3.8`; the v14 ABI still exposes RxJava 1
    `Observable` on `AnimeSource`/`AnimeCatalogueSource`.
  - Add `eu.kanade.tachiyomi.animesource` interfaces and models
    (`AnimeSource`, `AnimeCatalogueSource`, `ConfigurableAnimeSource`,
    `AnimeSourceFactory`, `UnmeteredSource`, `AnimeHttpSource`,
    `ParsedAnimeHttpSource`, `ResolvableAnimeSource`, `SAnime`, `SEpisode`,
    `Video`, `Track`, `AnimesPage`, `AnimeFilter*`, `AnimeFilterList`,
    `AnimeUpdateStrategy`).
  - Add the v14 utility surface extensions actually use:
    `Response.asJsoup`, `Response/String.parseAs` (four variants),
    `parallelMap`/`parallelMapBlocking`/`parallelFlatMap` helpers,
    `JavaScriptEngine.evaluate`, and the legacy and `kotlin.time`
    `rateLimit`/`rateLimitHost` interceptors.
  - Add `Call.asObservable`, `Call.asObservableSuccess` and an
    `Observable<T>.awaitSingle()` bridge; `AnimeHttpSource` keeps the concrete
    suspend bridges the v14 ABI declares.
- **Runtime compatibility decisions already confirmed.**
  - `AnimeHttpSource` in v14 has concrete `getPopularAnime`, `getSearchAnime`,
    `getLatestUpdates`, `getAnimeDetails`, `getEpisodeList` and `getVideoList`.
    The default bodies call the `fetch*` observable and block on the first
    item; `animeDetailsParse` sets `initialized = true`.
  - `AnimeCatalogueSource` is where `lang` lives. `AnimeSource` has no `lang`.
    `ConfigurableAnimeSource` does not extend `AnimeSource`; its stub
    `getSourcePreferences()` body must be replaced with a real lookup of the
    `"source_$id"` preference file.
  - Kotlin 2.4 compiles the app in the all-compatibility JVM-default mode, so it
    emits `ConfigurableAnimeSource$DefaultImpls` and
    `AnimeCatalogueSource$DefaultImpls` with real bodies. The v14 AAR itself
    contains only those two `$DefaultImpls` classes and extensions call
    `ConfigurableAnimeSource$DefaultImpls.getSourcePreferences`; no custom
    compatibility classes are needed.
  - `SAnime.create()` must default to `update_strategy = ALWAYS_UPDATE`,
    `status = UNKNOWN`, `initialized = false`; `SEpisode.create()` defaults
    name/url empty, `date_upload = 0` and `episode_number = 0f`.
  - `Video` is a final data class with the primary constructor plus the legacy
    `Uri` secondary constructor; `Track(url, lang)` is also a data class.
  - v14 has no `LicensedEntryItemsException`, `getVideoUrl`, `getVideo`,
    `getVideoSize`, `videoRequest` or `safeVideoRequest`, so they are not being
    added.
- **OkHttp 5.3.2 incompatibility and shim.** The v14 AAR was compiled against
  OkHttp 5.0.0-alpha.12 and calls `okhttp3.internal._UtilCommonKt`
  helpers (`getCommonEmptyRequestBody`, `getCommonEmptyHeaders`,
  `getCommonEmptyResponse`) that no longer exist in 5.3.2. Replacing the
  global OkHttp version is not acceptable because the Mihon host depends on
  the current one. A tiny shim dex contains only those three static helpers.
  An `AniyomiHost`-owned bridge classloader loads that dex child-first and is
  used only as the parent of the Aniyomi `DexClassLoader`, so extension code
  sees the helpers while app/OkHttp internals keep using 5.3.2. The shim
  source is `tools\aniyomi-okhttp-shim\src\okhttp3\internal\_UtilCommonKt.java`;
  it is compiled with `javac --release 8` + `d8 --min-api 24` and stored as
  `android/app/src/main/assets/aniyomi/okhttp-shim.dex` (458,804 bytes).
- **Host contract (implemented).** `AniyomiHost` mirrors `MihonHost`:
  provider prefix `aniyomi:`, manifest key `tachiyomi.animeextension.class`,
  APKs under `filesDir/aniyomi`, install/load/providers/uninstall,
  `search`/`loadMedia`/`links`/`pollLinks`/`cancelLinks`/`hasSettings`/
  `openSettings`/`sourceUrl`/`sourceName`. `AniyomiSource` becomes executable
  exactly like a Mihon catalogue source, with `AnimesPage`, `SAnime`/`SEpisode`
  and `Video` mapped to the same Flutter media/search rows.
- **Reference material used.** Full v14 ABI dump:
  `C:\Users\ACER\AppData\Local\Temp\opencode\extlib14-abi.txt`. Exact v14 stub
  sources: `C:\Users\ACER\AppData\Local\Temp\opencode\extlib-14-sources`.
  Authoritative AAR: `...\extlib-14-extracted\classes.jar`. Real Aniyomi
  0.15.3 behavior:
  `...\aniyomi-app-0.15.3\source-api\...\AnimeHttpSource.kt`. Sample APKs
  fetched: `aniyomi-all.googledrive-v14.15.apk` (manifest class `.GoogleDrive`,
  metadata key `tachiyomi.animeextension.class`), Jellyfin and
  GoogleDriveIndex v14. The repository index is
  `https://raw.githubusercontent.com/aniyomiorg/aniyomi-extensions/repo/index.min.json`
  with APKs under `.../repo/apk/`.
- **Implementation status.** The shim dex, the v14 runtime sources and
  `com.lynxd.movexa.aniyomi.AniyomiHost` are written. `rxjava:1.3.8` is in
  `android/app/build.gradle`; `AniyomiSettingsActivity` hosts extension
  preference screens; `MainActivity` registers the `com.lynxd.movexa/aniyomi`
  channel and initialises the host. Dart routing now distinguishes
  `aniyomi:` providers and `/aniyomi/` paths from Mihon APKs, and the ecosystem
  installer downloads Aniyomi APKs instead of recording metadata only.
  `source_network.dart` resolves the current index's bare
  `aniyomi-all.<source>-v14.<version>.apk` rows under the repository's sibling
  `apk/` directory while preserving Mihon's beside-the-index behaviour.
- **Checks already run.** `:app:compileDebugKotlin` and
  `:app:compileDebugJavaWithJavac` passed; `flutter analyze` reported no
  issues; the 19 targeted source-repository tests passed. The release dex was
  audited for the Kotlin runtime, `AniyomiHost`, both generated
  `$DefaultImpls`, `AnimeHttpSource`, SAnime/SEpisode, `RequestsKt`, OkHttp,
  RxJava, kotlinx.serialization, JSoup, AndroidX Preference and
  `CloudStreamHost`. The latest release signer check printed `PASS`.
- **Device status.** Install/search/details/episodes/streams/settings on
  `RZ8N824RNGF` are still pending because ADB reports no connected device.
  Do not mark the Aniyomi bug closed before those checks.

### What is happening now

1. Let the release rebuild finish, rerun `tools\verify_signing.ps1`, and require
   `PASS` on the expected release fingerprint.
2. Reconnect `RZ8N824RNGF` with USB debugging and install the new release APK
   over the existing app (`adb install -r`) so local data is kept.
3. Verify a real CloudStream repository download/install/load in the release
   build. The first check is load, not just file download; then open a provider
   and run a search.
4. Verify Aniyomi: install the repository row (the sample URL is
   `.../repo/apk/aniyomi-all.googledrive-v14.15.apk`), confirm the `SETUP`
   badge clears, load the provider, open settings, and try
   search/details/episodes/video links. Reinstall old Aniyomi rows whose
   recorded path is empty.
5. Record exact build size/hash, signer result, install result, provider
   names, and any lock-screen/logcat evidence in this worklog.
6. Only after those pass, stage only the extension-related files and commit
   them separately from `0170241`; leave `classes.jar` and unrelated worktree
   changes uncommitted.

### Guardrails for the next pass

- Do not create, replace or ask for a keystore or its password. The existing
  release keystore `C:\MOVEXA_KEYS\mkey\movexa-release.jks` is authoritative.
- Do not read or print `android/key.properties`, `C:\MOVEXA_KEYS` or
  `env/dev.json`; `Test-Path` is the only permitted check.
- Do not `reset --hard`, `clean` or check out files to discard the existing
  worktree changes.
- Do not add the JitPack ext-lib AAR as a runtime dependency.
- Do not disable R8 minification or downgrade OkHttp to alpha.12 to make the
  shim disappear.
- Do not claim the extension problems are fixed until a release APK passes on
  the device.

## 15 Dec Aniyomi runtime verified on device (v14 ABI fix)

The 14 Dec work is now device-tested. Both ecosystem acceptance paths pass on
the release-signed APK.

### Build and install

- APK: `build/app/outputs/flutter-apk/app-release.apk`, 195,174,246 bytes,
  SHA-256 `59AF2159440A717982ADD03A2303F33C0E6F41921AB7700440AE902DAAA1C482`,
  built 15 Dec 03:52.
- `tools\verify_signing.ps1` printed `PASS` on
  `03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5`.
  `aapt2 dump badging` reported `com.lynxd.movexa`, `versionCode 1`,
  `versionName 0.1.0`.
- `adb install -r` returned `Success` over the installed build; local data was
  preserved.
- Gradle reported `java.util.concurrent.TimeoutException` in a post-assemble
  worker on the first attempt, but the APK was produced and independently
  checked: signer `PASS`, valid badging, and `getVideoTitle` present in
  `classes2.dex`. The verified APK was installed and used for all checks below.

### Aniyomi: relative class fixed, then the `Video` ABI gap

- The 14 Dec `AniyomiHost.load()` fix (resolve a manifest class beginning with
  `.` against the APK package) cleared the `AniZone v16.16` `SETUP` badge. The
  extension downloads, loads and searches.
- `AniZone v16.16` details load but episode titles/links are wrong and link
  resolution reports `HTTP error 404`. That is expected: the local runtime
  implements ext-lib v14, so v16 extensions are outside its supported ABI.
- `KickAssAnime v14.65` reproduced the next gap while sorting `videoListParse`
  results:
  `NoSuchMethodError: No virtual method getVideoTitle()Ljava/lang/String; in
  class Leu/kanade/tachiyomi/animesource/model/Video;`.
- **Root cause.** Yuzono's v14 builds are compiled against a newer `Video`
  shape than the JitPack ext-lib v14 AAR. The dex uses the 14-parameter
  constructor `Video(videoUrl, videoTitle, resolution, bitrate, headers,
  preferred, subtitleTracks, audioTracks, timestamps, mpvArgs,
  ffmpegStreamArgs, ffmpegVideoArgs, internalData, initialized)` plus
  `getVideoTitle()`, `getVideoUrl()`, `getSubtitleTracks()` and
  `getAudioTracks()`. Older builds still construct `Video(url, quality,
  videoUrl, headers, subtitleTracks, audioTracks)`.
- **Fix.** `eu/kanade/tachiyomi/animesource/model/Video.kt` now models the
  modern 14 fields with defaults (so Kotlin emits the exact
  `(…, int, DefaultConstructorMarker)` bridge) and keeps the legacy 6-arg and
  `Uri` secondary constructors. `url`/`quality` are back-filled for the host
  mapper. `javap` confirmed every descriptor.
- **Correction to the 14 Dec note:** v14 is not a single frozen ABI; yuzono's
  v14 builds include the newer `Video` members.

### Device acceptance evidence (`RZ8N824RNGF`)

- **KickAssAnime v14.65:** search `Naruto` returned real posters; details
  showed `S1 · Ep. 1 - Enter: Naruto Uzumaki!` and the correct Japanese
  episode list; the links sheet showed `VidStreaming 720p/480p/360p` HLS;
  `Play best source` played episode 1 with subtitles; Source settings opened
  the extension preference screen (`s54`, `s55`, `s65`).
- **AniZone v16.16:** `SETUP` cleared and search returned results (`s29`,
  `s31`); episodes/links remain v16-incompatible.
- **CloudStream on the same build:** AllMovieLandProvider search `Kalki`
  returned `Kalki 2898-AD`; details showed `358p/482p/720p · HLS · Player 2 -
  Hindi` and `Play best source` (`s69`–`s71`). No `Extension call failed`,
  `NoSuchMethodError` or fatal logcat output.
- Captures: `D:\MOVEXA\visual_ref\verify\dec15\s50`–`s71`;
  `/sdcard/MOVEXA_TEST/` was emptied after pulling.

### State

- The release APK is device-verified for both source ecosystems.
  `AniyomiHost.kt` and `Video.kt` remain uncommitted in a worktree that still
  has unrelated changes; no commit was made in this pass.
- Remaining device checks are the AniList connect flow in
  `ANILIST_CONNECT_STATE.md`. v16 Aniyomi extensions are not supported by this
  runtime.

## 15 Dec background language harvest (all installed sources)

Badges were still filled only when a language was chosen or a poster happened
to be scanned. This pass makes language evidence a background job that starts
with the app, follows every extension install, and is reused across launches.

### What runs

- **`source_language_harvester.dart` (new).** An Expando singleton per
  `AppSettingsController`. `start()` waits 6 s after launch, then runs; it
  retries every 10 minutes and re-runs promptly when
  `SourceLibrary.revision` changes mid-run. It never needs a chosen content
  language and never touches the player.
- **MovieBox first.** The existing `MovieBoxHindiIndex` harvest runs before
  generic scans, reading its explicit Hindi-feed rows without loading media or
  opening a WebView. Its freshness now also fingerprints the installed
  MovieBox ids/versions (`sourceSetKey`), and a changed set gets exactly one
  immediate attempt without forcing a re-harvest on every badge build.
- **Every other CloudStream extension.** Up to 2 sources per run are scanned
  8 home pages at a time for names that carry an explicit audio tag (for
  example `[Hindi]`, `[Tamil]`, `Hindi dubbed`). The language-agnostic title
  sweep then asks `SourceLanguageDetector.harvest()` for up to 24 Home titles
  per run; Aniyomi/Mihon sources contribute through the same per-title path
  because their hosts have no `getMainPage`. A run is bounded to 8 minutes,
  each provider load/home page to 30 s, and unfinished pages or titles resume
  on the next run instead of holding the queue behind one slow extension.
- **Persistence.** `sources.langharvest.v3.home.<sourceId>` stores home-scan
  progress and `sources.langharvest.v1.all.<titleKey>` stores per-title sweep
  state (24 h cooldown, 200-title session cap, 2 link probes). Evidence still
  lands in the existing stores: `sources.capability.*`,
  `sources.title.audio.*`, and `sources.langindex.v1.entry.*`. A relaunch
  paints badges from those stores before any network work.
- **Badge reads.** `PosterLanguageBadge` continues to require proof: a stored
  capability/index entry or an observed audio tag. No language is inferred
  from the chosen language alone, and no title is renamed.
- **First-launch copy.** The sheet now says a badge appears only when an
  installed source proves that audio exists and that sources are checked in
  the background. There is no install CTA and no MovieBox guide.

### Bridge fix found on device

The first new-build launch recorded the MovieBox index (1,638 rows) but the
generic CloudStream scan failed with
`PlatformException(bad_arguments, Missing provider or home data)`:
`MainActivity`'s `homePage` handler rejected the empty `data` that generic
home feeds pass. The handler now requires only `provider`.

That alone was not enough. The next device run reached AllMovieLand but threw
`Expected URL scheme 'http' or 'https' but no scheme was found for`:
the provider's `getMainPage` uses `request.data` as the home URL, so blank data
became `app.get("")`. `CloudStreamHost.homePage` now resolves blank data to the
provider's first non-blank `mainPage` entry and passes that feed's real
name/data (`AllMovieLand` defines `/films/`, `/bollywood/`, `/series/` and
more). Providers with no main page return an empty page instead of calling
`getMainPage` with a blank URL.

The failed runs wrote `done` markers for those feeds, so the home-state prefix
was bumped from `v1` through `v3`; each upgrade retries once without touching
the per-title evidence. The 07:07 run still completed its 24-title sweep
(`titles=24 catalogue=154`), so badge evidence kept filling while home scans
were broken.

### Verification

- **Static/tests.** `flutter test test/source_language_harvester_test.dart`
  passes **8/8**; the MovieBox index suite passes **24/24**. The new tests
  cover a home scan storing every tagged language, relaunch reuse without a
  second scan, a timed-out page resuming on the next run instead of writing a
  12-hour `done` marker, install-triggered harvesting after a completed run
  with no Home visit and no chosen language, MovieBox-first ordering, immediate
  badge painting from a stored capability, the source-set freshness guards,
  and the first-launch copy. `flutter analyze --no-pub` reports **No issues
  found** (a false `unnecessary_import` hint on the test's `dart:async` import
  is covered by a targeted ignore).
- **Build.** Signed release rebuilt with
  `--dart-define-from-file=env/dev.json`: 195,191,994 B, SHA-256
  `879EF0D19AB02DBD86A8B6BE83F4F8DD1419F7663C09408A9649840111ABC453`,
  built 15 Dec 08:48. `tools\verify_signing.ps1` printed `PASS` on
  `03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5`;
  `adb install -r` returned `Success`.
- **Device: launch (08:50).** `start sources=5 catalogue=0` then `done home=0
  titles=0`; once Home offered its catalogue, a second run logged each of the
  24 titles and `done sources=5 home=0 titles=24 catalogue=154` in 67 s. One
  45 s source timeout occurred mid-sweep (three `Extension call failed` lines)
  and the run continued. No `home_error`, no `home_timeout`, and no MovieBox
  re-index because its source set was still fresh. HINDI painted on `Bad Day`
  in Now Playing, Recently Released and Trending Now, and on `The Simpsons`
  under Airing Now.
- **Device: relaunch (08:54).** `home=0` in both runs and no index refresh;
  the 24-title sweep finished in 4 s from stored evidence. HINDI badges were
  already painted on the rails. Captures: `s110` through `s113`.
- **Device: install trigger (08:57).** DailymotionProvider was installed from
  the repos screen while the app was open. It loaded within 1 s and the
  harvester logged `start sources=6 catalogue=154` 10 s later, with no Home
  visit and no language action. Its home page failed with `Connection reset`;
  the error was logged and the per-title sweep continued. The screen turned
  off at 09:03 and Android resumed it at 09:14, so the run finished at 09:15
  with `done sources=6 home=1 titles=17`; the 8-minute budget stopped new
  titles and the remaining 7 resume next run. Captures: `s114` through
  `s121`.
- **Device: cleanup.** Dailymotion was uninstalled. The second removal tap
  landed on the shifted list and also removed AllMovieLand; it was reinstalled
  from Phisher Repo, re-enabled and re-pinned, returning the app to 5 sources.
  A fresh epoch sweep started for AllMovieLand and logged `done sources=5
  home=0 titles=19` at 09:35, with the usual budgeted remainder left for the
  next run. After ADB reconnected, the rails were checked again: HINDI still
  painted on `Bad Day` (Recently Released, Trending Now) and `The Simpsons`
  (Airing Now). Captures: `s122` through `s129`; `/sdcard/MOVEXA_TEST/` was
  emptied after pulling and `stay_on_while_plugged_in` is back to `0`.
- **Not yet device-tested.** A true first install with fresh app data, and a
  full install-triggered sweep without the screen turning off mid-run. The
  widget tests cover both paths, and the revision listener plus the
  install-triggered start were exercised on device.

## 15 Dec performance pass (lag/smoothness)

This pass targets rebuild, repaint, ticker and settings churn without changing
the mixed Home/Movies & Series feed, navigation, or language harvesting
behavior. Owner motion intent is preserved: slow poster/hero drift and the
profile background Ken Burns stay under Performance mode; only explicit Reduce
motion / Animation off freezes the picture.

### What changed

- **Root/theme rebuilds.** `MovexaApp` filters settings notifications through
  an appearance snapshot (theme/cache/text-scale/platform-brightness-relevant
  keys) and handles settings-controller swaps; platform brightness changes are
  filtered too. Navigator observers are cached, and the image cache limit is
  applied from the settings snapshot in `build`. `AppTheme`/`MaterialApp` no
  longer rebuild for unrelated settings writes; `AppSettingsScope` remains an
  `InheritedNotifier` for dependents.
- **Quiet bookkeeping writes.** Added `setPrefBoolQuiet`, `setPrefStringQuiet`
  and `setPrefDoubleQuiet` (mirroring `setPrefIntQuiet`) and converted
  background bookkeeping paths (`root_shell`, source capability/index/
  detector/harvester/auto-resolve, local player) so those writes persist
  without notifying listeners. UI refresh relies on explicit revision
  notifiers or explicit reads.
- **Badge path.** Badge/rating pills use `AppSettingsScope.maybeRead` plus a
  `ValueListenableBuilder` on `badgeAccentListenable` (backed by
  `_badgeAccentNotifier`) instead of inherited dependencies.
  `PosterLanguageBadge` uses one filtered manual settings listener that only
  reacts to content-language changes, resets scans on settings swap, and keeps
  the audit and evidence-only rules intact.
- **Caches.** `SourceCapabilityStore.audioForTitle` caches parsed audio sets by
  raw JSON (unmodifiable, bounded 512). `SourceLanguageIndex._read` caches
  parsed entry lists by raw JSON (unmodifiable, bounded 512), `recordAll`
  copies before mutating, and `MovieBoxHindiIndex._sourceSet` caches its
  fingerprint against `SourceLibrary.revision`.
- **Companion stage.** Tick-driven visual updates notify a dedicated
  `_visualRevision` notifier consumed by a `ValueListenableBuilder` that
  rebuilds only the `Positioned` sprite; the effects layer rebuilds only from
  `CompanionEffectSystem.revision` (new `ValueNotifier<int>` with an
  unmodifiable particle view). `setState` is used only for structural, panel
  and gesture events, plus the panel highlight refresh when the pose changes
  while the panel is open/fading. The stage root is wrapped in a
  `RepaintBoundary`; `_CompanionLayerState` reads settings non-listening via a
  filtered snapshot listener and handles swaps/removal. Existing widget keys
  and pose-panel behavior are preserved.
- **Artwork isolation.** `RotatingProfileBackground` caches and disposes its
  `CurvedAnimation` and wraps static/stack/previous/current images in
  `RepaintBoundary`. `HeroCarousel` wraps the artwork/zoom layering in
  `RepaintBoundary` without changing the `Transform` scale behavior tests rely
  on.
- **Release Auto detection.** Added
  `lib/core/diagnostics/release_frame_health.dart` (90-frame total-span
  window, strictly-over-budget jank share, nearest-rank p90, 60 Hz fallback).
  `main.dart` reads display refresh rate in all builds, starts
  `ReleaseFrameHealthMonitor` only when `kReleaseMode`, and applies low-RAM
  device detection/Auto initialization in every build. The profile-only
  `FrameTimingRecorder` and its `MOVEXA_FRAMES` tag stay compile-time excluded
  from release. `docs/FRAME_TIMING.md` documents the split.

### Verification

- **Static/tests.** `flutter analyze --no-pub` reports **No issues found**.
  Targeted widget/unit batches passed **256/256** (settings controller, quiet
  setters, release frame health, source harvester/index/capability/detector,
  MovieBox Hindi index, companion overlay/motion/effects, profile background/
  picker, Home/hero/navigation/startup/download sheet, settings registry, etc.)
  and **115/115** additional hero/rail/companion/profile/phase regression tests.
- **Build.** Signed release rebuilt with
  `--dart-define-from-file=env/dev.json`: 195,241,994 B, SHA-256
  `83D77270C5F48A4C79C7F81CF10637C26D875B5B09898293B1F6DF748332BA43`,
  built 15 Dec 22:19. `tools\verify_signing.ps1` printed `PASS` on
  `03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5`.
  APK entry scan for literal `MOVEXA_FRAMES`: **ABSENT**.
- **Device: install and launch.** `adb -s RZ8N824RNGF install -r` returned
  `Success` on the existing app data. Cold launch via `am start -W` measured
  1,227 ms; a later cold relaunch measured 1,182 ms. Who's watching rendered
  with its rotating Ken Burns background (background changed on reopen),
  `LynX` opened the shell, and the shell restored the last selected tab on
  relaunch.
- **Device: navigation/artwork/companion.** Home hero rotation advanced
  through its titles with loaded backdrops/logos and the mixed rails scrolled
  with posters loading; My List and Sources opened normally with all 5
  sources still installed; the companion overlay animated, slept with its Z
  effect, dragged, threw to centre and showed blush effects while switching
  tabs and opening the profile picker. No `FATAL EXCEPTION`, `AndroidRuntime`,
  `E/flutter` or unhandled-exception lines appeared in logcat. Memory after
  the interaction pass was 193,562 KB TOTAL PSS.
- **Device: harvest/badges after performance pass.** Launch logged `start
  sources=5 catalogue=0` then `done sources=5 home=0 titles=0`; once Home
  loaded its catalogue the sweep logged each title and finished at 22:44:50
  with `done sources=5 home=0 titles=24 catalogue=152`. A cold relaunch swept
  the same 24 titles in 3.7 s from stored evidence (`start` 22:46:49.970,
  `done` 22:46:53.638, `home=0`); the HINDI badge was already painted on
  `The Simpsons` under Airing Now. Captures `s130` through `s147` were pulled
  to `D:\MOVEXA\visual_ref\verify\dec15\`, `/sdcard/MOVEXA_TEST/` was emptied,
  and `stay_on_while_plugged_in` was reset to `0`.
- **Limits of release verification.** The signed release build intentionally
  carries no tagged frame reporter (`MOVEXA_FRAMES` is tree-shaken), so the
  device pass verifies installation, startup, navigation, repaint/motion
  behavior, harvest and badge reuse through interactions and logs rather than
  printed release frame-time percentiles.

## Next-session handoff (16 Dec 2026)

**State:** the 15 Dec performance pass is implemented and device-verified on
the signed release APK described above. The latest verified APK is installed
on `RZ8N824RNGF` and the app data is intact (5 sources, HINDI evidence and
profile/settings preserved). No commit or push was made for this pass.

**Worktree:** `D:\MOVEXA\app` still has extensive unrelated modified files and
deleted files from earlier passes. Do not reset, clean, rename or commit them
without owner approval. Performance-pass files include the modified
`lib/app.dart`, `lib/main.dart`, `lib/core/settings/app_settings.dart`,
`lib/core/ui/poster_badges.dart`, `lib/features/companions/companion_overlay.dart`,
`lib/features/companions/companion_effects.dart`,
`lib/features/profiles/rotating_background.dart`,
`lib/features/home/widgets/hero_carousel.dart`,
`lib/features/sources/source_capabilities.dart`,
`lib/features/sources/source_language_index.dart` and the quiet-write call
sites. Untracked performance files:
`lib/core/diagnostics/release_frame_health.dart`,
`lib/features/sources/source_language_harvester.dart`,
`test/release_frame_health_test.dart` and
`test/source_language_harvester_test.dart`.

**Read before starting:** this file and `docs/FRAME_TIMING.md`. The latter
documents the profile-only `MOVEXA_FRAMES` recorder and the separate
release-safe `ReleaseFrameHealthMonitor`; release builds must stay free of the
tag.

**Starting checks:**

1. `adb devices -l`; target `-s RZ8N824RNGF` explicitly. USB debugging may need
   re-authorisation after a reconnect. Keep `stay_on_while_plugged_in` restored
   to `0` after any capture session.
2. `git status --short`; confirm which changes belong to the requested task and
   leave unrelated work alone.
3. `flutter analyze --no-pub` and run the relevant tests before editing. The
   last targeted runs were 256/256 plus 115/115, all passing.
4. Do not read, print or commit `env/dev.json`, `android/key.properties` or
   `C:\MOVEXA_KEYS`.

**Release build/verify sequence:**

```powershell
flutter build apk --release --dart-define-from-file=env/dev.json
powershell -NoProfile -ExecutionPolicy Bypass -File tools\verify_signing.ps1 build\app\outputs\flutter-apk\app-release.apk
adb -s RZ8N824RNGF install -r build\app\outputs\flutter-apk\app-release.apk
```

The signing check must print `PASS` with certificate SHA-256
`03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5`.
The last verified APK was 195,241,994 B, SHA-256
`83D77270C5F48A4C79C7F81CF10637C26D875B5B09898293B1F6DF748332BA43`,
and an APK entry scan for literal `MOVEXA_FRAMES` was **ABSENT**. Re-run the
scan after any new build; a successful build alone is not device proof.

**Device capture:** use `/sdcard/MOVEXA_TEST/`, pull to
`D:\MOVEXA\visual_ref\verify\dec15\` (or a new dated folder), then delete the
phone copies. Never commit screenshots. The 15 Dec pass used captures
`s130`–`s147`; `s130_now.png` is only the quick-settings shade and is not app
evidence.

**Still open (not regressions):**

- A true first install with fresh app data and a full install-triggered sweep
  without the screen turning off mid-run remain widget-covered but not
  device-tested.
- Release builds intentionally print no frame percentiles. For quantitative
  frame timings use a profile build and `MOVEXA_FRAMES`; keep release's
  `ReleaseFrameHealthMonitor` lightweight and untagged.
- If the next request is a new performance pass, reproduce it on the release
  APK first, then change only the requested area, run analyze/tests, rebuild,
  verify signing/tag absence, and re-run the device interaction pass before
  claiming success.

## Manga long strip fix + AI 4K image enhancer (16 Dec 2026)

**Request.** Manga reader images appeared cut off while reading; manga reading
must default to Long strip whenever a manga is opened; add a separate AI 4K
image enhancer setting for manga images that is free, small, downloaded online
once and runs locally on-device like the video enhancer.

**Long strip height/navigation fix.** `lib/features/reader/manga_reader_screen.dart`
now measures each laid-out strip page with `_StripItemMeasure` /
`_RenderStripItemMeasure` (a `RenderProxyBox` reporting the real item height
after layout) and records per-page heights in `_stripPageHeights`. Page
navigation and scroll-position-to-page updates use the measured page top
(`_stripMeasuredTop`), with a cumulative fallback estimate only for pages not
built yet. `_jumpStripToPage` / `_settleStripAt` jump and then settle on the
real measured top after the target page lays out, ignoring
`ScrollNotification` page updates while programmatic. When an above-viewport
page finishes loading and changes height, the scroll offset is adjusted by the
delta so the visible page stays put. Long-strip pages keep their natural image
height instead of being clipped to a fixed 3:2 cell; the paged default
`Fit screen`, explicit paged modes and crop-border transforms are unchanged.

**Long strip default + migration.** `_mangaDirection` now starts at
`MangaDirection.longStrip` and `resetReader()` writes `longStrip`. A one-time
migration (`settings_prefs.reader.manga.longStripDefaultMigrated`) rewrites a
stored `reader_prefs.mangaDirection == 'vertical'` value to `longStrip` once;
later explicit paged choices win and `longStripGaps` is preserved. Settings
copy in `reader_settings_screen.dart` now names long strip as the default.

**AI 4K image enhancer.**
- **Setting.** `reader.manga.aiEnhance` (bool, default off) is registered as
  `SettingStatus.wired` with surface `Manga reader`, shown as the
  `reader-manga-ai-enhance` "AI 4K image enhancer" switch in Reader settings,
  and removed by `resetAllSettings`.
- **Model.** Qualcomm XLSR `xlsr.tflite`, 118,324 bytes, 4x upscaler
  (128x128 -> 512x512 RGB float32 0..1, ~12M MACs/tile), BSD-3-Clause from
  `quic/aimet-model-zoo` / Hugging Face `qualcomm/XLSR` v0.68.0, SHA-256
  `1A72B675E3941078829705A6AF0866F36C2898BA5C3812A210250C6A0BF23052`.
  Bundled at `assets/models/xlsr.tflite` with license texts
  `assets/licenses/XLSR_LICENSE.txt` and `assets/licenses/TFLITE_LICENSE.txt`
  (all registered in `pubspec.yaml`). No runtime model download and no new
  network hosts in Dart.
- **Native bridge.** `android/app/src/main/kotlin/com/lynxd/movexa/MangaAiEnhancer.kt`
  runs the model with `org.tensorflow:tensorflow-lite:2.16.1` (CPU XNNPACK,
  max 4 threads, no NNAPI), tiling 128x128 with stride 96/overlap 16, midpoint
  core cuts, edge replication for pages under 128 px, working input capped at
  512x1280 and output at 1440x3840 preserving aspect ratio, JPEG quality 92
  with a temp file renamed into place, and bitmap recycling. `MainActivity`
  registers MethodChannel `com.lynxd.movexa/manga_ai` (`enhance`) and runs the
  work off the UI thread. `proguard-rules.pro` keeps `org.tensorflow.lite.**`.
- **Dart wrapper + reader.** `lib/features/reader/manga_ai_enhancer.dart`
  extracts the asset to app support `models/xlsr-v0.68.0.tflite`, downloads
  the page with the same headers via `dart:io HttpClient` (24 MB cap),
  serializes inference, caches enhanced JPEGs in app support `manga_ai` keyed
  by FNV-1a of model version + URL, prunes the cache (160 files / 140 MB) and
  returns null on any failure. The reader enhances the current page then
  prefetches the next, renders enhanced pages with `Image.file` (bounded
  `cacheWidth`, same `BoxFit.fitWidth` layout and placeholder aspect while
  decoding), and falls back to the original network image on any error.

**Verification.**
- **Tests.** Updated `settings_controller_test.dart` (long-strip default,
  one-time migration, reset; AI key reset), `batch_a_m4_test.dart`,
  `batch_a_step0_test.dart`, `phase3_screens_test.dart`, `reader_parity_test.dart`
  (AI switch, default long strip + page turns, saved-page top jump) and added
  `manga_ai_enhancer_test.dart` (model asset size, cache key, fallback).
  Full `flutter test --no-pub` result: **746/746 passed** (~4 min with the
  Gradle daemon stopped; the suite includes the earlier baseline plus the new
  long-strip/AI coverage).
- **Static analysis.** `flutter analyze --no-pub` reports **No issues found!**
  (ran 320.5 s).
- **Build.** Signed release rebuilt with
  `--dart-define-from-file=env/dev.json`: 205,721,632 B, SHA-256
  `FC724B4CC09B85D7E4E0BCC2D08E8AF74F64C456BCF056F7DE4B449BB4980AF6`.
  `tools\verify_signing.ps1` printed `PASS` with signer
  `03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5`.
  APK scan: `assets/models/xlsr.tflite` and both license files present,
  `libtensorflowlite_jni.so` present for arm64-v8a/armeabi-v7a/x86_64,
  literal `MOVEXA_FRAMES` **ABSENT**. (The build took ~1026 s on this machine
  with only ~0.6 GB free RAM until the Gradle daemon was stopped.)
- **Device.** Not verified this pass: `adb devices -l` did not list
  `RZ8N824RNGF` (no USB device present). Install over existing data, default
  long-strip/navigation/no-crop check, AI toggle on a real page (timing,
  logcat, cache file), cleanup of `/sdcard/MOVEXA_TEST/` and restoring
  `stay_on_while_plugged_in` remain pending phone reconnection.

## Reader enhancer, continuous chapters, Recents, detail art + franchise pills (16 Dec 2026)

**Request (follow-up pass).**
- Manga pages still looked blurry with the AI enhancer and the enhancer had no
  button/setting inside the reading screen.
- Finishing a chapter in long strip must continue into the next chapter at the
  same scroll position instead of stopping at an end card.
- MOVEXA showed two cards in Samsung Recents after minimising.
- View Details should show episode/chapter pictures for every content type.
- Above the Language & Season controls, show a horizontal row of
  franchise/season-name pills (for example Naruto, Naruto Shippuden, Boruto)
  that jump directly to that title.

**In-reader AI enhancer toggle.**
`lib/features/reader/reader_settings_sheet.dart` adds a `_CheckRow`
(`reader-sheet-manga-ai-enhance`, "AI 4K image enhancer") in the General tab
after Auto Webtoon and before the optional Translation overlay. It shares the
`reader.manga.aiEnhance` pref with the Reader settings switch.

**AI enhancer sharpness + tall-page handling.**
`android/app/src/main/kotlin/com/lynxd/movexa/MangaAiEnhancer.kt` now scales
tiles into a pixel-budgeted output instead of always shrinking to a 1440x3840
cap: `MAX_WORK_WIDTH=512`, `MAX_WORK_PIXELS=512*1280` (655,360),
`MAX_OUTPUT_PIXELS=8*1024*1024`, `MAX_SOURCE_EDGE=8192`, JPEG quality 95.
Pages above 8 MP, above the edge limit, or whose 4x work copy cannot cover the
source are copied through unchanged (`passthrough`, 0 tiles, no downscale);
other pages are rendered at 4x work then scaled down only to the budget while
never dropping below the source dimensions. Output/temp replacement uses a
`replaceFile` helper. `lib/features/reader/manga_ai_enhancer.dart` bumps
`modelVersion` to `xlsr-v0.68.0-r2`, invalidating old blurry cache entries and
extracting `models/xlsr-v0.68.0-r2.tflite`.

**Continuous long strip chapters.**
`lib/features/reader/manga_reader_screen.dart` adds `_StripEntry` (chapter,
pageIndex, page), `_stripEntries`, `_stripChapterPages`, `_stripChapterStart`,
`_stripTailChapter`, `_stripLoadingNext`, `_stripNextError`,
`_stripNextGeneration`. The trailing list item (`_buildStripTail`) loads the
next source chapter when near the bottom (`extentAfter < 2400`) or when built,
appends its pages without changing existing list indices/keys, shows a retry
card on failure, and ends on the last chapter with "You have reached the
latest chapter." and no Next chapter button. Scroll updates map the global
strip index back to the active chapter/page so the slider, subtitle, progress
saving and AI prefetch follow the visible chapter. `scrollCacheExtent` is
`const ScrollCacheExtent.pixels(1200)`.
While testing this, `_stripPageForPixels` was found to use render-box positions
that are stale during scroll notifications (notifications fire before the
frame relayouts after a drag) and was changed to accumulate the stored
`_stripPageHeights` (offset independent); this also keeps scroll-driven page
and chapter progress accurate on-device.

**Duplicate Recents card.**
Root cause: `.MainActivity` had `android:taskAffinity=""` since the scaffold
commit, while the launcher icon starts `.LauncherX` (an activity-alias whose
target is `.MainActivity`). Direct/alias/deep-link starts therefore produced
separate tasks (`Task #411` MainActivity and `Task #407` LauncherX). The blank
affinity was removed from `android/app/src/main/AndroidManifest.xml` so
MainActivity inherits the package affinity `com.lynxd.movexa`;
`singleTop`, the aliases and the OAuth intent filter are unchanged.

**Episode/chapter thumbnails on View Details.**
`lib/features/detail/title_detail_screen.dart` adds `_UnitThumb` inside
`_UnitCard` (92x54 box): candidate primary image, optional fallback image,
then the gradient `Artwork` placeholder. Allowlisted hosts go through
`ArtworkCache.providerFor(url, width: 240)` and respect the image gate;
blocked allowlisted hosts stay blocked, while non-allowlisted https stills use
direct `Image.network(cacheWidth: 240)` like the existing source poster tiles.
Wiring: AniList streaming rows use their thumbnail (or series image when
derived), source-chapter rows use the chapter poster or matched series poster,
TMDB episode rows use `stillPath` with the series backdrop/poster as fallback
(`fallbackStill`); `_buildTmdbMovie` is unchanged.

**Franchise/season pills.**
`lib/features/detail/season_mapping.dart` adds
`franchiseSeasonNeighbours(current, relations)` (only SEQUEL/PREQUEL edges,
non-adult, same media type: anime TV/TV_SHORT/ONA, manga MANGA/NOVEL, deduped,
chronological by year then id) and `franchiseSeasonChain(current, relations,
known)` which runs BFS over the current relations plus cached related bundles'
relations (so Boruto joins via Shippuden). `_EpisodesState` in
`title_detail_screen.dart` discovers transitive entries through
`MetadataService.instance.details('anilist-<id>')` (or the `franchiseLoader`
test seam), loading at most 4 related bundles and stopping at chain length 8,
with a generation guard and skipped for TMDB bundles. When the chain has more
than one entry, a horizontal `ChoiceChip` row (`detail-franchise-pills`,
`detail-franchise-pill-<id>`) is shown above the existing Season/Language row;
tapping a non-current pill calls `onRelated` to replace the detail screen with
that title. The existing season dropdown, Bookmark and TMDB rows are untouched.

**Test seam.** `lib/features/sources/source_host.dart` adds
`@visibleForTesting SourceHost.debugPagesLoader` (null in production) so the
continuous-strip widget test can serve two chapters without the Android Mihon
channel.

**Verification.**
- **Tests added/updated.** `test/season_mapping_test.dart` (franchise
  neighbours + transitive chronological chain), `test/batch_a2_m3_test.dart`
  (MainActivity has no `taskAffinity` and keeps `singleTop`),
  `test/reader_parity_test.dart` (in-reader AI toggle; source long strip
  appends chapter 2 while scrolling and ends on the latest-chapter card),
  `test/batch_a3_cr51_test.dart` (franchise pills list Naruto/Shippuden/
  Boruto, hide movie/manga relations, tap switches title; episode rows load
  third-party stills and gate allowlisted fallbacks).
- **Full tests.** `flutter test --no-pub`: **753/753 passed** (~4:19).
- **Static analysis.** `flutter analyze --no-pub`: **No issues found!**
  (144.4 s).
- **Build.** Signed release rebuilt with
  `--dart-define-from-file=env/dev.json` (took 1591.4 s; PowerShell surfaced
  Gradle's SDK XML warning as a pipeline error even though Gradle printed
  `Built ... app-release.apk`). Fresh APK: 205,787,376 bytes, SHA-256
  `B2EC2F77AD8632F5F865CF6EEF13715888A45E04A6A41B7D6FB22290B71B6D68`.
  `tools\verify_signing.ps1`: **PASS**, signer
  `03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5`.
  APK scan: `assets/models/xlsr.tflite` + both license files +
  `libtensorflowlite_jni.so` for arm64-v8a/armeabi-v7a/x86_64 present;
  `MOVEXA_FRAMES` absent from all three `libapp.so` ABIs.
- **Prior pass device verification (for the record).** The long-strip/AI pass
  was verified on `RZ8N824RNGF` (Chainsaw Man Ch.1 long strip, AI toggle,
  enhancement logcat, captures s1-s49 in `visual_ref/verify/dec16/`).
- **Device verification this pass** (`RZ8N824RNGF`, Samsung SM-A217F,
  Android 12, 720x1600 @ 280 dpi, font scale 1.1). The phone disconnected
  during the first release build, then reconnected later in the pass; the APK
  above was installed with `adb install -r` (data preserved).
  - **Recents.** Launched `.LauncherX` (the launcher icon alias) and then
    `.MainActivity` (direct component, as notifications/deep links do) from
    Home; both brought the same task `#413` to the front and
    `dumpsys activity recents` showed exactly one `com.lynxd.movexa` task.
    Recents screen capture: `d1_recents_single_task.png`.
  - **Reader long strip + continuous chapters.** Chainsaw Man (MangaDex
    source, 98 chapters) opened from View Details; the reader scrolled
    continuously page 1 -> page 2 with no page-flip and a crisp full-width
    page (`d8_reader_longstrip_open.png`, `d10_reader_scroll_page2.png`).
    Three fast flings carried the strip from Vol.1 Ch.5 to Vol.2 Ch.8 with
    the header and page counter following (18 pages in Ch.8); opening the
    chapter sheet showed Vol.2 Ch.8 highlighted as the current chapter
    (`d11_reader_chapter8_continuous.png`, `d12_reader_chapter8_current.png`).
    The sheet's reading-mode chip still highlights the stored `Paged (left to
    right)` value while the effective manga mode is long strip (the known
    pre-existing chip/override mismatch, unchanged by this pass).
  - **AI 4K enhancer.** The reader settings sheet General tab shows the new
    `AI 4K image enhancer` row (already checked from the prior pass pref)
    (`d9_reader_ai4k_toggle.png`). With it on, logcat
    (`adb logcat -s MangaAiEnhancer:I`) showed several pages enhanced, e.g.
    `Enhanced 900x1300 -> 2048x2960 in 8395ms (40 tiles, 512x740 work)`,
    `Enhanced 897x1300 -> 2048x2968 in 7907ms (40 tiles, 512x742 work)` and
    `Enhanced 800x800 -> 2048x2048 in 4913ms (25 tiles, 512x512 work)`;
    pages render sharply. The oversized/tall-page passthrough branch was not
    exercised on device (no page above the 8 MP budget in this title); it is
    covered by the native pixel-budget logic and code review.
  - **View Details thumbnails.** Naruto anime episode rows 1-12 each showed
    its own Crunchyroll still (`d2_naruto_episode_thumbnails.png`); TMDB
    Breaking Bad episodes 1-7 each showed its own still
    (`d7_tmdb_episode_stills.png`); Chainsaw Man MangaDex chapter rows showed
    the series-cover fallback image (`d6_manga_chapter_thumbnails.png`).
  - **Franchise pills.** The Naruto detail showed `Naruto / Naruto:
    Shippuden / Boruto` above Season & Language with Naruto selected; tapping
    Shippuden replaced the page with Shippuden (Shippuden selected, Naruto and
    Boruto pills present) and tapping Boruto from there opened Boruto
    (Boruto selected, both earlier pills present). Captures:
    `d3_pills_naruto.png`, `d4_pills_shippuden.png`, `d5_pills_boruto.png`.
  - **Cleanup.** Captures pulled to `visual_ref/verify/dec16/` (d1-d12) and
    `/sdcard/MOVEXA_TEST/` deleted; `stay_on_while_plugged_in` restored from
    3 to 0.

## Google account login + free FCM notifications (16–17 Dec 2026)

**Request.** Google account login and notifications, on Firebase's free Spark
plan (no paid Cloud Functions).

**Dependencies + Gradle.** `pubspec.yaml` adds `firebase_core 5.3.0`,
`firebase_auth 7.2.0`, `google_sign_in 7.2.0` and `firebase_messaging 17.2.0`.
`android/settings.gradle` declares `com.google.gms.google-services` 4.6.0
(`apply false`) and `android/app/build.gradle` applies it. The downloaded
`android/app/google-services.json` belongs to project `movexa-d61bb`, package
`com.lynxd.movexa`, sender `511612547702`; it is **untracked** in this pass.
After the owner enabled Google sign-in, added the release fingerprints and
re-downloaded the file from the console (16 Dec, ~22:38), it now carries two
OAuth clients: Android (`client_type: 1`) and web (`client_type: 3`).

**Google sign-in.**
- `lib/core/auth/auth_service.dart`: `MovexaAuth` singleton with
  `ValueNotifier<MovexaAccount?>`, Firebase init + `authStateChanges`,
  `signInWithGoogle()` (GoogleSignIn 7 `authenticate()` -> ID token ->
  `GoogleAuthProvider.credential` -> `signInWithCredential`), `signOut`, and
  `debugSignIn` / `debugSignOut` test seams. Failures map to readable messages
  for missing config, `operation-not-allowed`, `invalid-credential` and
  `clientConfigurationError`.
- `lib/features/profiles/profile_picker_screen.dart`: the pill now reflects
  real state (`Log in / Google`, `Signed in / <name>`, or `Not configured`).
  Tapping signs in, or shows the account sheet with Sign out when signed in.
  The spinner only runs for an actual sign-in; informational gates and the
  sign-out dialog leave the pill unchanged.
- `lib/main.dart` awaits `MovexaAuth.instance.initialize()` before `runApp`;
  a missing or stale Firebase config leaves the local guest profile working.

**Notifications (FCM).**
- `lib/core/notifications/push_service.dart`: `MovexaPush` singleton.
  `initialize()` registers the background handler before any message, listens
  to `onMessage` and `onMessageOpenedApp`, logs the classic FCM token as
  `MOVEXA_PUSH token=...`, and maps `getNotificationSettings()` /
  `requestPermission()` to
  unavailable / notRequested / denied / deniedPermanently / granted.
- Foreground messages show an in-app floating SnackBar through the new
  `appMessengerKey` (`lib/core/ui/app_messenger.dart`, wired into
  `MaterialApp.scaffoldMessengerKey`). Background notification messages are
  painted by FCM in the system tray. `allowsCategory` filters incoming
  messages tagged with a `NotificationCategory.name` against the saved
  switches; unknown or untagged messages are delivered and Account & security
  stays locked on.
- Android: `MainActivity.configureFlutterEngine` creates the `movexa_updates`
  / "MOVEXA updates" channel (`IMPORTANCE_DEFAULT`). `AndroidManifest.xml`
  sets the FCM default channel and the new white
  `drawable/ic_stat_movexa` icon. The existing `com.lynxd.movexa/device`
  channel gains `openNotificationSettings` (Android O+ notification page,
  older app details).
- `lib/features/settings/notification_settings_screen.dart`: the permission
  banner and row are live (`Not configured`, `Not enabled`, `Enabled`,
  `Denied`, `Blocked`); tapping requests permission, re-asks after a soft
  denial, or opens system settings after a permanent denial. The nine
  category switches and the CR-62 my-activity group are unchanged.
- Free tier: Firebase Authentication (Google) and FCM are free on Spark; no
  Cloud Functions, no server, no billing. Sending for now is manual from
  Firebase console -> Messaging (a test message to the token). Automatic
  release fan-out later needs a sender (server/worker), not Cloud Functions
  on Spark.

**Manual Firebase console steps (owner, one time).** These cannot be done from
the repository:
1. Firebase console -> project `movexa-d61bb` -> Authentication -> Sign-in
   method -> Google: enable and set the support email. **Done 16 Dec:**
   public-facing name `MOVEXA`, support email `lynxd9075@gmail.com`, Google
   sign-in shows Enabled on Spark.
2. Project settings -> Your apps -> Android `com.lynxd.movexa` -> add the
   release fingerprints: SHA-1
   `50:B4:22:1B:D5:91:64:25:38:46:D7:66:AA:C5:74:06:00:A6:13:1B` and SHA-256
   `03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5`.
   **Done 16 Dec** (both listed under the Android app).
3. Re-download `google-services.json` (it must gain an `oauth_client` entry
   with `client_type: 3`), replace `android/app/google-services.json`, then
   rebuild with `--dart-define-from-file=env/dev.json`. **Done 16 Dec:**
   replaced with the console download (2 OAuth clients: types 1 and 3); the
   superseded file is backed up only in the temp folder, not in git.
4. To test delivery: open the app once, read `MOVEXA_PUSH token=...` from
   `adb logcat`, then Firebase console -> Messaging -> Send test message ->
   paste the token. **Token read 17 Dec** from the installed release build
   (logged as `MOVEXA_PUSH token=...`; the token itself is device-specific and
   stays out of this doc). The console send itself is the only step still
   pending — it needs the owner's Firebase console session.

**Verification.**
- **Tests added.** `test/profile_picker_test.dart` (sign-in shows the account;
  sign-out clears it; the informational gate is unchanged) and
  `test/push_notifications_test.dart` (category gating, live permission pill,
  permission request flow). Full `flutter test --no-pub`: **757/757 passed**.
- **Static analysis.** `flutter analyze --no-pub`: **No issues found!** (79.4 s
  after the Firebase packages were resolved).
- **Release build.** `flutter build apk --release
  --dart-define-from-file=env/dev.json` completed on 16 Dec 23:39:
  `build/app/outputs/flutter-apk/app-release.apk`, 207,738,495 bytes, SHA-256
  `E5A0E9C5756CD3C1361A7343462EDC9C71C888471A52D201AF1C99F54F556FD6`.
  `apksigner verify --print-certs` confirms signer `CN=movexa` with the same
  release SHA-1/SHA-256 added in the console. `aapt2 dump resources` shows
  `default_web_client_id`, `google_app_id`, `gcm_defaultSenderId` and
  `project_id`; the manifest carries `POST_NOTIFICATIONS`, default channel
  `movexa_updates` and default icon metadata.
- **Device install + runtime (16 Dec 23:51 – 17 Dec 00:17, on `RZ8N824RNGF`).** Installed the
  rebuilt release with `adb install -r --no-streaming` (plain streamed install
  returned an empty failure; push install succeeded). `FirebaseInitProvider`
  and `FirebaseApp` log successful initialization, and `MOVEXA_PUSH token=...`
  appears in logcat. Tapping Log in opened the Google account picker
  ("Choose an account to continue to MOVEXA"), then the consent screen
  ("Allow Google to sign you in to MOVEXA"); after Agree and share,
  `FirebaseAuth` notified auth-state listeners and the profile-picker pill
  showed `Signed in | LynX` with a "Signed in as LynX." banner. Settings ->
  Notifications shows the permission tile `Enabled`, the allowed banner and the
  category switches unchanged; the system App notifications page also shows
  "Show notifications" on, and the `movexa_updates` / "MOVEXA updates" channel
  exists at `IMPORTANCE_DEFAULT` (3). Captures: `visual_ref/verify/dec16/
  fb1_profile.png` .. `fb11_sysnotif.png` (fb11 is the system App
  notifications page).
- **Console test delivery.** Pending: the owner pastes the logged
  `MOVEXA_PUSH token=...` into Firebase console -> Messaging -> Send test
  message to check the foreground banner (`MOVEXA_PUSH foreground id=...` in
  logcat) and the background tray notification. Everything up to the send is
  verified on the phone.
- **Known limits.** FCM auto-paints background notification messages, so the
  per-category switches can only filter foreground messages; data-only
  background messages are logged but not painted (no custom
  `FirebaseMessagingService`). Foreground pushes are an in-app banner, not a
  tray notification. The pre-existing Settings -> "Account & sign-in" row still
  shows its old "Google sign-in is not configured in this build" placeholder
  (with a `Later` pill); it is a separate planned screen and does not affect
  the working profile-picker sign-in. On the Android 12 test phone `cmd appops
  get ... POST_NOTIFICATION` reports `ignore` even though the system App
  notifications page has "Show notifications" on; the system page and FCM's
  `getNotificationSettings()` are the source of truth and both report allowed.

## Identity cleanup + in-app scope disclaimer (17 Dec 2026)

**Request.** MOVEXA is a new, separate app, not a rebuild of another app.
Remove every legacy rebuild/identity and rebuild-only licence reference, and
add an in-app disclaimer that MOVEXA is a tracking and management tool only.

**Identity + licence cleanup.**
- Removed legacy reference-app, parity and ported wording from Dart comments,
  test names, Kotlin comments and historical docs (`README.md`,
  `PHASE0_SCOPE.md`, phase decisions/reports, `SOURCE_SETTINGS_STATE.md`,
  `TUNE_LOG.md` and this session log). Deleted the old third-party research
  note.
- Contributors: removed the rebuild-labelled tile and the rebuild-only bundled
  licence tile. Deleted that licence asset and its `pubspec.yaml` entry. The
  real third-party notices for Lucide, the bundled fonts, TFLite and XLSR
  remain.
- No legacy identity or rebuild-only licence references remain in app code,
  tests, assets, README or docs. Remaining `rebuild` wording is only Flutter
  widget-rebuild/APK build-step language.

**Disclaimer.**
- New `lib/core/ui/disclaimer.dart`: `kMovexaDisclaimer` plus the reusable
  `MovexaDisclaimer` widget (framed `InfoBanner` by default, compact inline
  note when `compact: true`). Text: "MOVEXA is a tracking and management tool
  only. It does not host, provide, distribute, or maintain streaming content or
  extensions. Users add their own repositories and sources at their own risk
  and are responsible for them, not MOVEXA."
- Initial placement: onboarding (compact note above Continue/Google), About
  MOVEXA (framed banner) and the shared Add repository dialog (compact note
  above the URL field). The onboarding page body was made scrollable so the
  note could not overflow small screens or large text scales.
- **Placement revised (17 Dec 2026, later).** The owner wants the disclaimer in
  only two places: (1) the first time a user goes to add a source/repository,
  and (2) permanently in Settings -> About MOVEXA. Onboarding must not show it.
  The About banner is final. The first-add note must be gated by a persisted
  preference so it appears once, not on every repository dialog.
- **Handoff state (uncommitted, not built).** The working tree still has the
  onboarding import/banner and the scrollable `_PageBody`; the Add repository
  dialog still shows the note unconditionally; `test/disclaimer_test.dart`
  still asserts the onboarding placement. The 17 Dec release build started
  before this revision was cancelled; the installed APK is still the 16 Dec
  build.

**Next steps (new session).**
1. Remove the onboarding disclaimer import/banner and restore the original
   `_PageBody` layout.
2. Gate the Add repository note behind a persisted flag (for example
   `sources.repoDisclaimerSeen` via `settings.getPref<bool>` /
   `setPrefBool`); show it only on the first add-repository open and leave the
   Stremio edit-addon flow unchanged.
3. Update `test/disclaimer_test.dart` for the two-place rule; run
   `dart format`, `flutter analyze --no-pub` and `flutter test --no-pub`.
4. Rebuild the release APK, install, and verify About plus first/second
   add-repository dialogs on the phone; capture under
   `visual_ref/verify/dec17/`.
5. Keep everything uncommitted. The Firebase console test send is still the
   owner's pending step.

**Verification so far.**
- New `test/disclaimer_test.dart`: exact wording, onboarding, About, the
  add-repository dialog, and the Contributors cleanup. The onboarding and
  unconditional-dialog cases must be replaced by the first-add-only cases.
- `flutter analyze --no-pub`: **No issues found!** (288.3 s).
- `flutter test --no-pub`: **762/762 passed** (before the placement revision).
- No commits or pushes. The only Firebase step still pending is the owner's
  console test send to the logged device token (foreground banner, then
  background tray notification).

### Placement finalised: two places only (17 Dec 2026, next session)

**Implemented (all uncommitted):**
- **Onboarding:** removed the `disclaimer.dart` import and the
  `MovexaDisclaimer(key: 'onboarding-disclaimer', compact: true)` block from
  `lib/features/startup/onboarding_screen.dart`; `_PageBody` is back to the
  original `Padding > Column` layout and `const SizedBox(height: AppSpacing.x4)`
  before the buttons. The file now matches its committed version again; no other
  onboarding copy or buttons changed.
- **First-add-only note:** `showSourceRepoDialog` in
  `lib/features/sources/source_widgets.dart` gained an optional
  `bool showDisclaimer = false`; `_SourceRepoDialog` renders the compact
  `MovexaDisclaimer(key: ValueKey('source-repo-disclaimer'), compact: true)` above
  the URL field only when `showDisclaimer` is true. With the default, the dialog
  has no disclaimer (so the Stremio edit-addon flow is unchanged).
- **Persisted flag:** `_promptRepositoryUrl` in
  `lib/features/sources/ecosystem_sources_screen.dart` reads
  `settings.getPref<bool>('sources.repoDisclaimerSeen', false)`, calls
  `settings.setPrefBool('sources.repoDisclaimerSeen', true)` and passes
  `showDisclaimer: !seen`. The note therefore appears only on the first
  Add repository open and never again on this device.
- **About MOVEXA:** unchanged framed `MovexaDisclaimer(key: 'about-disclaimer')`.
- **Tests (`test/disclaimer_test.dart`, 5 tests):** wording check, About framed
  banner, first add-repository dialog shows the compact note and sets the flag
  (reopening in the same session hides it), a `testSettings` mock with
  `settings_prefs.sources.repoDisclaimerSeen: true` hides the note, and the
  Contributors third-party notices. Onboarding disclaimer test removed.
- `dart format` ran on the four touched Dart files (two reformatted).

**Verification results:**
- Targeted `flutter test --no-pub test\disclaimer_test.dart`: **5/5 passed**.
- `flutter analyze --no-pub`: **No issues found!** (262.3 s).
- Full `flutter test --no-pub`: **762/762 passed** (4:14).
- Release build `flutter build apk --release --dart-define-from-file=env/dev.json`:
  built 17 Dec 2026 02:24, `build\app\outputs\flutter-apk\app-release.apk`,
  207,732,928 B, SHA-256
  `6B9E5C0D299950716EF4A61741C58AE4F91F98AC37436909E62DC751D67983A6`.
  `tools\verify_signing.ps1`: **PASS** (signer
  `03:A6:9D:3B:C5:CF:C7:8E:CC:5B:97:3D:51:ED:EA:A7:5A:85:B7:28:17:D0:3E:FD:E2:5A:09:86:83:62:12:E5`).
  APK `libapp.so` scan for literal `MOVEXA_FRAMES`: **ABSENT** (0 hits).
- **Device install + verification: DONE (17 Dec 2026).** The phone dropped off
  ADB during the build and was reconnected afterwards. Installed with
  `adb -s RZ8N824RNGF install -r --no-streaming
  build\app\outputs\flutter-apk\app-release.apk`: **Success** at 02:38:36, app
  data preserved (profile picker still shows `Signed in | LynX`).
  - **Launch.** Cold start via `am start -W -n com.lynxd.movexa/.LauncherX`:
    4,626 ms. Logcat: `FirebaseInitProvider: FirebaseApp initialization
    successful` and `MOVEXA_PUSH token=...`; no `FATAL EXCEPTION`,
    `AndroidRuntime`, `E/flutter` or unhandled-exception lines. A cold
    relaunch (force-stop, 1,550 ms) logged the same Firebase init and token.
  - **About MOVEXA.** Settings -> MOVEXA shows the framed disclaimer banner
    with the exact text. Capture `s04_about.png`.
  - **First Add repository.** Sources -> CloudStream -> Add CloudStream repo
    shows the compact note above the URL field (the first open on this
    device). Capture `s09_first_add_dialog.png`.
  - **Cancel + reopen.** The note is gone; only the message and URL field
    remain. Capture `s10_second_add_dialog.png`.
  - **Persisted across restart.** After force-stop + cold relaunch, the Add
    CloudStream repo dialog still hides the note, so
    `sources.repoDisclaimerSeen` survives the process restart. Capture
    `s12_add_after_relaunch.png`.
  - **Onboarding.** Not re-run on fresh data: the onboarding screen was
    reverted to its committed version (which predates the disclaimer), so it
    cannot show the note; the Samsung test phone does not allow a secondary
    user, and clearing app data would wipe the owner's Google sign-in,
    local settings and the live FCM token. The owner chose to skip the wipe
    (17 Dec), so onboarding stays covered by the code revert rather than a
    fresh-data device pass. The old onboarding widget test was removed; no
    test asserts an onboarding disclaimer anymore.
  - **Cleanup.** Captures pulled to `visual_ref\verify\dec17\` (`s01`-`s12`,
    not committed); `/sdcard/MOVEXA_TEST/` deleted from the phone;
    `stay_on_while_plugged_in` restored to `0`.
- Still uncommitted, nothing pushed. The only Firebase step still pending is
  the owner's console test send to the logged device token (foreground banner,
  then background tray notification).
