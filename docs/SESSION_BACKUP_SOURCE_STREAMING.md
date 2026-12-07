# MOVEXA — source / streaming session backup

**Backup created:** 7 December 2026, end of the repository-import session.
**Project:** `D:\MOVEXA\app` (Flutter, Android, `com.lynxd.movexa`).
**Git HEAD at backup:** `39856c4 feat: add local source management and settings flow`
plus the working-tree changes listed below (committed locally as the backup commit; **not pushed**).
**Phone:** `RZ8N824RNGF` (Samsung SM-A217F) connected; leave it untouched while ADB drives it.
**Batch B:** not started. Do not start it in the next session.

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
- CloudStream `.cs3` execution is **not implemented**. Do not tell the owner
  streaming works until it does.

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
