# MOVEXA Phase 3 plan — local discovery and library

**Status:** implementation complete; verification and report in progress.
**Date:** 28 November 2026.
**Work copy:** `D:\MOVEXA\app`.
**Spec:** `D:\MOVEXA\SPEC_V2` (read-only except the explicitly requested decision notes).
**Kit handoff:** `D:\MOVEXA\MOVEXA_HANDOFF` (read-only).
**Visual source:** `D:\MOVEXA\visual_ref` (`INDEX_PC.md`, `BY_SCREEN.md`, `GAPS.md`).

---

## 1. What Phase 3 is

`07_PHASE_PLAN_V2.md` §5 defines Phase 3 as **local discovery and library**: every discovery,
detail, reader and library surface built against local fixtures, with no accounts, network,
sources, playback or downloads.

The phase follows the standing visual rules: the old-app screenshots decide look, layout, order,
proportions, colours, shapes and states; the spec decides behaviour; the kit decides numbers. A
measured pixel count is `[OBSERVED]` and only locates the matching kit token.

**Scope change recorded by the user:** the app has exactly **four** content types — Anime,
Movies & Series (default), Manga and Novels. Songs and Visuals are removed everywhere, not
deferred. This supersedes the five-type text in the phase plan and is locked as `D-TOK-31`.

---

## 2. Visual references

The index is a first complete pass: 393 unique representative frames, classified from the 17
contact sheets. Frames opened at full size are marked **High** in `INDEX_PC.md`.

| Screen | Screenshot IDs | What was matched | What differs on purpose and why |
|---|---|---|---|
| S02 Onboarding | **no visual reference** | — | Follow S02 and the kit; guest path only. |
| S04 Home | U-0001–U-0004, U-0017–U-0018, U-0031, U-0094, U-0097–U-0103, U-0110–U-0111, U-0113, U-0118, U-0123, U-0223, U-0226, U-0382, U-0390 | Full-bleed hero, centred title, metadata line, View Details pill, quick tiles, rails, floating glass dock, separate round menu button. | Four-type switcher and four dock tabs (user decisions); original placeholder art; no third-party posters. |
| S05 Search | U-0009-U-0016, U-0384-U-0385 | Rounded search field, back arrow, Recent searches + Clear all, history chips, sort/year/status/format/genre filters. | Type-scoped copy and Universal Search grouping (four types); voice entry is a permission-stub sheet, not a real microphone. The reference's filter button is absent because per-type filter sets are unapproved. |
| S06 My List | U-0124, U-0273 | Library header, All + type tabs, 3-column poster grid, status labels, search and overflow. | Four types only; no Songs/Visuals tabs; local status labels. |
| S07 Downloads | U-0007, U-0196–U-0198, U-0349–U-0350 | Search-downloads field, Episodes/Manga/Novels tabs, private location row, empty state, delete-all dialog. | Four-type shell with local fixture rows; no network download, storage query or permission. |
| S08 History | U-0093, U-0095–U-0096, U-0195, U-0229–U-0230, U-0347 | Day groups (Today/Yesterday/date), poster rows, Continue Watching, empty state. | Incognito is a local preference; no account sync. |
| S09 Schedule | U-0081–U-0087, U-0231, U-0387–U-0388 | Week strip, Today, day list, All/Mine filter, time rows. | Local calendar fixtures; alerts are local toggles, not delivered notifications. |
| S10 Genres | U-0091–U-0092, U-0112, U-0119, U-0227 | Genre grid with wide label tiles. | Four-type genres; original gradients. |
| S11 See all | U-0005–U-0006 | 3-column poster grid, rating badge, title, expanded-card transition. | Kit See-all geometry; original art. |
| S12 Person | U-0022–U-0025, U-0120–U-0122 | Name, bio, Read more, Voiced by avatars, Appears in grid. | Local fictional people; no real names or third-party portraits. |
| S13 Lists hub | U-0386 | Schedule & lists entry row. | Hub content follows S13; only the entry row has a frame. |
| S29 Title detail | U-0019–U-0021, U-0026–U-0030, U-0032–U-0042, U-0077–U-0080, U-0088, U-0104–U-0109, U-0114–U-0117, U-0125, U-0232–U-0246, U-0268–U-0271, U-0389 | Full-bleed hero, title/meta, white Play pill, Download, Auto Resolve, description, cast/creators, bottom actions, Episodes/Cast/Relations/Details, manga Read. | No source resolution or Auto Resolve engine; trailer is a local placeholder; comments are Phase 5. |
| S30 Trailer | **no visual reference** | — | Local placeholder player per S30. |
| S34 Manga reader | **no visual reference** | — | Follow S34 + S47; landscape reader. |
| S35 Novel reader | **no visual reference** | — | Follow S35 + S47; landscape reader. |
| S36 Chapter downloads | U-0007, U-0196 | Manga tab, private location, empty state. | Local chapter rows only; no network. |
| S37 Profile picker | U-0134 | Title, subtitle, round avatars, Add tile, Manage profiles pill. | Three tiles in one row (You, Kids, Add) vs the reference's two profiles + Add below; R8 user override enlarges avatar/title/pill. |
| S54 Backup | U-0279 | Backup & Restore rows. | Local file envelope only; no cloud. |
| S83 Recycle bin | **no visual reference** | — | Follow S83 + S06 row patterns. |

Full per-screen coverage and missing states are in `D:\MOVEXA\visual_ref\BY_SCREEN.md` and
`GAPS.md`. Screens with no frame are listed in the Phase 3 report.

---

## 3. Screens and features

| Spec | Screen | Phase 3 work |
|---|---|---|
| S02 | Onboarding | Guest path only: intro pages, local profile, skip/continue; no Google account. |
| S05 | Search | Scoped search for the active type, Universal Search grouped across all four types, local recent searches, voice permission stub. The metadata filter sheet is not built because per-type filter sets are `[UNKNOWN] Q-16`; only the type-scope chips exist. |
| S06 | My List | All + four type tabs, global saved-item search, status labels, edit mode, delete to Recycle Bin. |
| S07 | Downloads | Local Episodes/Manga/Novels shell, private location row, empty and populated fixture states. |
| S08 | History | Day groups, dedupe, Continue Watching, incognito banner, clear history. |
| S09 | Schedule | Local week calendar, day list, All/Mine filter, time-of-day rows. |
| S10 | Genres | Genre grid scoped to the active type. |
| S11 | See all | Poster grid for a Home row, rating badge, detail entry. |
| S12 | Person | Local person page with bio, credits and appears-in. |
| S13 | Lists hub | Entry points for Schedule, Genres and library lists. |
| S29 | Title detail | Hero, metadata, actions, description, cast/relations/details, episode list, library status, manga/novel actions. |
| S30 | Trailer | Local placeholder player, no network. |
| S34 | Manga reader | Local sample pages, page navigation, progress save. |
| S35 | Novel reader | Local sample chapters, font/size controls, progress save. |
| S36 | Chapter downloads | Local chapter download state, pause/resume/delete fixtures. |
| S54 | Backup | Local JSON backup/restore of lists and settings; schema 1; no tokens. |
| S83 | Recycle bin | Restore or permanently delete library items. |

**Features:** canonical local content IDs, 24-title fictional catalogue (6 per type), type-scoped
Home rows, local history, local release calendar, local readers, local backup/restore and recycle
bin.

---

## 4. Build order

1. **Theme tokens.** Add Phase 3 geometry/type tokens to `app_theme.dart`; no hard-coded colours,
   sizes or radii outside the theme.
2. **Content model.** `ContentType`, `LibraryEntry`/`HistoryEntry`/`DeletedEntry`, mock catalogue and
   mock library fixtures.
3. **State.** Persist the selected type, library, history, recycle bin, recent searches and
   incognito in `AppSettingsController`; add local backup/restore.
4. **Shell gate.** Splash → onboarding (new user) → Who’s watching → four-tab shell.
5. **Discovery.** S05, S09, S10, S11, S12, S13.
6. **Library.** S06, S07, S08, S83.
7. **Detail and readers.** S29, S30, S34, S35, S36.
8. **Settings wiring.** S54 backup, About build stamp, route flags.
9. **Verification.** `flutter pub get`, `flutter analyze`, `flutter test`, debug APK, scans and
   `docs/PHASE3_REPORT.md`.

Commits follow the milestones: theme/model, screens, verification/docs.

---

## 5. Out of scope

- Network, Firebase, backend, login, Google account, secrets, keystores.
- Real sources, source resolution, Auto Resolve, streaming services, trackers.
- Video playback, real trailers, real downloads, DRM, Cast, TV.
- Comments, chat, shared watchlists, account deletion/export.
- Token balance, Premium state, S74 and token UI (Phase 6/7).
- Songs and Visuals (removed by D-TOK-31).
- Cloud backup, sync and native icon switching.
- Third-party posters, logos, avatars, brand art.

---

## 6. Acceptance checks

- Every content type opens the correct detail and action; Movies & Series is the default and the
  selection persists.
- Switching type changes Home, My List, Watch List and Search content.
- Universal Search groups results across all four types without changing the selection.
- Home Watch List shows progress and See All opens S08.
- My List has an All tab plus four type lists; global saved-item search works.
- History groups by day and respects incognito.
- Schedule shows a calendar and a day list.
- Readers open, page and save progress locally.
- Local backup restores lists and settings without tokens.
- Recycle Bin restores a deleted library item.
- No network call is required for any check.
- `flutter analyze` 0 issues; all tests pass; debug APK builds; scans clean.

---

## 7. Known constraints

- `11_ZANGETSU_PRIORITY_DECISIONS.md` was referenced by the user but is absent from `SPEC_V2`;
  the phase proceeds from the locked decisions and the screen specs.
- No `adb` device is confirmed, so R7 side-by-side capture may be unavailable; differences are
  listed from the reference and the widget tree.
- Third-party posters and logos are unavailable; original gradients and initials are used.
- The visual index is a first pass; some states remain unindexed (`GAPS.md`).
