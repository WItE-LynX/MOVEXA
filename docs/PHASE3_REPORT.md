# MOVEXA Phase 3 report — local discovery and library

**Status:** complete. STOP before Phase 4.
**Date:** 28 November 2026.
**Work copy:** `D:\MOVEXA\app`.
**Plan:** `docs/PHASE3_PLAN.md`. **Decisions:** `docs/PHASE3_DECISIONS.md`.
**Visual index:** `D:\MOVEXA\visual_ref\INDEX_PC.md`, `BY_SCREEN.md`, `GAPS.md`.
**Build stamp:** `2026-11-28 07:25` (shown on About).

---

## 1. Result at a glance

| Gate | Result |
|---|---|
| `flutter pub get` | Green (run by analyze, test and build). |
| `flutter analyze` | **0 issues**. |
| `flutter test` | **53 passed, 0 failed**. |
| `flutter build apk --debug` | Green. |
| APK bytes | **185,083,669** |
| APK LastWriteTime | **2026-11-28 07:26:09** |
| APK SHA-256 | **11A819F1E0398D50E02CCA611CABC06822AD9111C0772B85F1BFCBEE69360462** |
| Build-stamp freshness | `2026-11-28 07:25` found inside `assets/flutter_assets/kernel_blob.bin`. |
| Visual capture (R7) | Not available: `adb devices` lists no device. |
| Network / secrets | None added. |

The APK is the same byte length as the baseline and Phase 2.2 builds
(185,083,669 bytes), so freshness is proven by the different SHA-256, the new
LastWriteTime and the build stamp embedded in the binary.

---

## 2. Screen results

Status meanings: **IMPLEMENTED** = the Phase 3 scope is usable; **PARTIAL** = usable with a named gap;
**NOT IMPLEMENTED** = absent. “KEPT / CHANGED / NEW” compares the build with the visual reference and
the spec.

| Screen | Status | Spec file | KEPT / CHANGED / NEW | Deviations |
|---|---|---|---|---|
| S02 Onboarding | IMPLEMENTED (guest path) | `S02_Onboarding.md` | **NEW**; no visual reference. | Google sign-in is a Phase 6/7 surface and only explains that it is unavailable. Three intro pages, Skip and guest finish. |
| S04 Home (type switching) | IMPLEMENTED | `S04_Home.md` | **KEPT** the Phase 2.2 shell, hero, rails and dock; **CHANGED** content by type; **NEW** four-type fixtures. | Original placeholder art; no third-party posters. |
| S05 Search | **PARTIAL** | `S05_Search.md` | **KEPT** field, results rows, recents and voice permission stub; **CHANGED** scope to four types; **NEW** Universal Search grouping. | The metadata filter button/sheet (sort, year, status, format, genre) is not built because per-type filter sets are `[UNKNOWN] Q-16`. Voice is a permission explanation, not capture. |
| S06 My List | IMPLEMENTED | `S06_My_List.md` | **KEPT** header and grid; **CHANGED** All + four type tabs; **NEW** inline search, edit mode, status labels and Recycle Bin. | Tracker tab is absent because no tracker is connected; local-only list. |
| S07 Downloads | IMPLEMENTED (local shell) | `S07_Downloads.md` | **KEPT** Episodes/Manga/Novels tabs, private-location row and empty state; **CHANGED** to local fixtures; **NEW** local pause/resume/delete states. | No network download, file write, permission or free-space query. |
| S08 History | IMPLEMENTED | `S08_History.md` | **KEPT** day groups and rows; **CHANGED** to local progress; **NEW** incognito and clear-history. | No account sync or cross-device dedupe. |
| S09 Schedule | IMPLEMENTED | `S09_Schedule.md` | **KEPT** week strip, day list and All/Mine filter; **CHANGED** to local releases; **NEW** local alert toggles. | Alerts are not delivered notifications. |
| S10 Genres | IMPLEMENTED | `S10_Genres.md` | **KEPT** genre grid; **CHANGED** to the active type's genres; **NEW** original gradient tiles. | No loading/error because the catalogue is local and constant. |
| S11 See all | IMPLEMENTED | `S11_See_All.md` | **KEPT** three-column poster grid and expanded card; **NEW** rating badge and detail entry. | Original art. |
| S12 Person | IMPLEMENTED | `S12_Person.md` | **KEPT** bio, voiced-by and appears-in; **CHANGED** to fictional local people. | No real names or third-party portraits. |
| S13 Lists hub | IMPLEMENTED | `S13_Lists_Hub.md` | **KEPT** the Schedule & lists entry row; **NEW** the hub itself with Schedule, Genres, History, My List, Downloads and Recycle Bin. | Only the entry row has a visual reference; the hub layout follows the settings-row pattern. |
| S29 Title detail | IMPLEMENTED (local metadata) | `S29_Title_Detail.md` | **KEPT** hero, actions, description, Episodes/Cast/Relations/Details and manga Read; **CHANGED** to local metadata; **NEW** library status, trailer entry and reader entry. | Auto Resolve, sources, playback, comments and tokens are absent. Trailer is a placeholder. |
| S30 Trailer | IMPLEMENTED (placeholder) | `S30_Trailer.md` | **NEW**; no visual reference. | Local placeholder surface; no video, network or DRM. |
| S34 Manga reader | IMPLEMENTED (sample) | `S34_Manga_Reader.md` | **NEW**; no visual reference. | Local sample pages, page slider, progress save; portrait shell only (`C-36` open). |
| S35 Novel reader | IMPLEMENTED (sample) | `S35_Novel_Reader.md` | **NEW**; no visual reference. | Local sample chapters, font size, line height and theme; portrait shell only. |
| S36 Chapter downloads | IMPLEMENTED (local states) | `S36_Chapter_Downloads.md` | **KEPT** Manga tab, private-location row and empty state; **NEW** local chapter rows and states. | No network transfer or storage query. |
| S37 Who’s watching | IMPLEMENTED (R8 override) | `S37_Profile_Picker.md` | **KEPT** title, round avatars, Add tile and Manage profiles pill; **CHANGED** to three tiles in one row; **NEW** adaptive gap. | User override: avatar 96, title 36, gap 8–32; kit values are 72/32/16. Logged in `TUNE_LOG.md`. |
| S54 Backup & Restore | IMPLEMENTED (local) | `S54_Backup.md` | **KEPT** Backup/Restore rows and cloud gate; **CHANGED** local rows from stubs to working actions; **NEW** schema-1 envelope, validation and confirm-before-restore. | Stored in SharedPreferences, not a user file; no cloud, account or token. |
| S83 Recycle Bin | IMPLEMENTED | `S83_Recycle_Bin.md` | **NEW**; no visual reference. | Restores or permanently deletes library entries; no account trash. |

### Visual references used

| Screen | Frames |
|---|---|
| S04 Home | U-0001–U-0004, U-0017–U-0018, U-0031, U-0094, U-0097–U-0103, U-0110–U-0111, U-0113, U-0118, U-0123, U-0223, U-0226, U-0382, U-0390 |
| S05 Search | U-0009–U-0016, U-0384–U-0385 |
| S06 My List | U-0124, U-0273 |
| S07 Downloads | U-0007, U-0196–U-0198, U-0349–U-0350 |
| S08 History | U-0093, U-0095–U-0096, U-0195, U-0229–U-0230, U-0347 |
| S09 Schedule | U-0081–U-0087, U-0231, U-0387–U-0388 |
| S10 Genres | U-0091–U-0092, U-0112, U-0119, U-0227 |
| S11 See all | U-0005–U-0006 |
| S12 Person | U-0022–U-0025, U-0120–U-0122 |
| S13 Lists hub | U-0386 |
| S29 Title detail | U-0019–U-0021, U-0026–U-0030, U-0032–U-0042, U-0077–U-0080, U-0088, U-0104–U-0109, U-0114–U-0117, U-0125, U-0232–U-0246, U-0268–U-0271, U-0389 |
| S36 Chapter downloads | U-0007, U-0196 |
| S37 Profile picker | U-0134 |
| S54 Backup | U-0279 |

**No visual reference:** S02, S30, S34, S35, S83. These follow the spec and kit only (R4).

---

## 3. What was built

- **Content model:** four-type `ContentType`, 24 original titles (six per type), local catalogue search,
  genre index and entry lookup.
- **State:** persisted content type, library statuses, history, recycle bin, recent searches, incognito,
  one-time demo seed and local backup/restore.
- **Discovery:** Search (scoped + Universal), Schedule, Genres, See all, Person, Lists hub.
- **Library:** My List, Downloads shell, History, Recycle Bin.
- **Detail and readers:** Title detail, Trailer placeholder, Manga reader, Novel reader, Chapter downloads.
- **Shell:** onboarding guest path, splash gate, four-tab dock, Home type switching, route wiring.
- **Settings:** working local Backup & Restore; About build stamp.
- **Docs:** visual rules, tune log, number audit, Phase 3 plan, decisions and this report.

The four dock tabs remain **Home**, **My List**, **Sources**, **Profile**, in that order, with Home
active by default. Icons: `home_rounded`, `bookmark_border_rounded`, `extension_outlined`,
`person_rounded`.

---

## 4. Verification scans

| Scan | Result |
|---|---|
| Secrets (`api_key`, `client_secret`, password, bearer, `sk-…`) | **None** in `lib`. |
| Old identity (`Zangetsu`, `zangetsu`) | **No code or UI use.** Only historical report/decision filenames mention it. |
| Firebase / Supabase / HTTP / network images | **No imports or calls.** `INTERNET` remains in the existing manifest but nothing uses it. |
| Keystores / `key.properties` / `google-services.json` | **None.** Only `key.properties.example` exists. |
| Raw hex colours outside `app_theme.dart` | **None.** All colour values now live in `AppColors`. |
| Raw `fontSize:` outside `app_theme.dart` | **None.** All type sizes now live in `AppText`. |
| Songs / Visuals | Removed from UI, search, library, notifications and settings. Only code comments record the removal. |
| Chat | Removed from notification categories and visible copy. Gated S72 route remains catalogued but unreachable, as `C-24` requires. |
| Token / Premium UI | No balance, purchase, price or card field. Gate copy explains later phases only. |
| Comments / shared lists / export / deletion | Absent. |
| TODO / FIXME / HACK | **None.** |
| Third-party art | **No new images.** All Phase 3 art is gradients and initials; existing kit/provider assets are unchanged. |

Remaining deliberate exceptions:

- `INTERNET` permission is inherited from the Flutter template; no network API is imported or called.
- Provider logos (AniList, MAL, Simkl, TMDB) are existing Phase 1 kit assets used only in service gates,
  not as content artwork.
- The historical `Zangetsu` string appears only in docs describing what was removed.

---

## 5. Bugs found and fixed during verification

1. **S54 was still a stub.** The backup methods existed in `AppSettingsController`, but the screen still
   said “later phase” and had no actions. It now creates, lists and restores a schema-1 envelope, with a
   confirmation dialog and validation failure message.
2. **Universal Search header overflowed** with the test font and could overflow with large text scaling.
   The type label is now `Flexible` with ellipsis.
3. **Title detail unit rows triggered a Flutter `ListTile` ink assertion** inside a coloured
   `DecoratedBox`. Each `ListTile` is now wrapped in a transparent `Material`.
4. **Songs/Visuals copy was still visible** in the drawer and Lists hub, and a “Music playlists / Phase 4”
   row contradicted `D-TOK-31`. The row and copy were removed.
5. **Chat notification category remained** after chat was deferred. It was removed from the enum, icon
   map and copy.
6. **Raw colours and font sizes** in Phase 3 screens were moved into `AppColors`/`AppText` tokens.

---

## 6. Tests

`flutter test` → **53 passed, 0 failed**. New coverage:

- `test/phase3_screens_test.dart`
  - scoped Search by default, Universal grouping across four types, selection unchanged;
  - My List defaults to the active type, shows status labels and the All tab;
  - manga detail opens the local reader and saves Chapter 1 history.
- `test/settings_controller_test.dart`
  - content type default and persistence;
  - library status, recycle bin and history persistence;
  - local backup round-trip, type/library restore and invalid-schema rejection.

Existing Home, navigation, profile picker, route catalogue, settings and service-gate tests remain green.

---

## 7. Phase 4 leftovers and re-scope warning

The phase plan still names Phase 4 as **“Songs and Visuals UI”**. That scope is superseded by
`D-TOK-31`, which removed both verticals from v1. **Phase 4 must be re-scoped before any work starts.**
No Phase 4 code, route, mock data or copy has been added.

Other work intentionally left for later phases:

- Real metadata, sources, Auto Resolve, streaming services and trackers.
- Playback, real trailers, real downloads, DRM, Cast and TV.
- Comments, chat, shared watchlists, account deletion/export.
- Sign-in, sync, cloud backup, token balance and Premium purchase UI.
- Search metadata filters (`Q-16`), real voice capture, adult/teen filtering.
- Fullscreen landscape readers/player (`C-36` open).
- Notification delivery and quiet hours.
- Native app-icon switching.

---

## 8. Decisions and conflicts

All Phase 3 decisions are in `docs/PHASE3_DECISIONS.md` (P3-D01–P3-D24). Key points:

- Four types, Movies & Series default; `D-TOK-31`.
- Scoped search by default; Universal Search never changes the selection.
- Five library statuses; delete goes to the Recycle Bin.
- Local backup schema 1; no tokens.
- S37 keeps the R8 size override.
- No visual reference means spec + kit, never invention.
- Portrait-only readers/trailer until `C-36` is decided.

R9 conflicts logged: four tabs vs five-tab spec, four types vs five/seven-type text, My List All tab,
S37 layout/size, and reader/trailer orientation. `SPEC_V2/05_CONFLICTS.md` is reconciled to
**37 conflicts** with C-37 and the four-type decision.

---

## 9. Phone checklist

1. Install `app-debug.apk`; open About and confirm the stamp `2026-11-28 07:25`.
2. Confirm the dock order Home, My List, Sources, Profile; Home is active.
3. Switch Anime → Movies & Series → Manga → Novels; confirm hero, rows, My List and Watch List change.
4. Search a genre with the scoped toggle; then use All types and confirm grouped results and unchanged
   section.
5. Save a title, change its status, delete it, restore it from Recycle Bin.
6. Open a manga title → Read; page forward; reopen and confirm saved progress.
7. Open a novel title → Read; change font size and theme; reopen and confirm progress.
8. Open History, Schedule and Genres; confirm local rows and the empty states.
9. Create a local backup, change the library, then restore and confirm the library returns.
10. Check text scaling at 1.3× and 2.0× for overflows on Search, My List and Title detail.
11. Rotate the device; confirm the shell stays portrait (expected until `C-36`).
12. Disable Wi-Fi/data; confirm every Phase 3 screen still works.

---

## 10. Final state

- Branch state: all Phase 3 work is committed after this report.
- Previous baseline: `9fffa8b phase2.2: reference shell, home rails and profile picker`.
- Phase 3 is closed; **do not start Phase 4** until its scope is re-decided after `D-TOK-31`.
