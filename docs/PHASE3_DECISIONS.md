# MOVEXA Phase 3 decisions

**Status:** recorded during implementation.
**Date:** 28 November 2026.
**Scope:** decisions taken while building Phase 3 (local discovery and library) that were not
already locked by the user. Each row is changeable; the last column says where.

Locked user decisions (four content types, `D-TOK-31`; visual-reference rules R1–R9; S37 size
override) are not repeated here. They are recorded in `SPEC_V2/00_DECISIONS_LOCKED.md`,
`docs/VISUAL_REFERENCE_RULES.md` and `docs/TUNE_LOG.md`.

| ID | Decision | Why | How to change later |
|---|---|---|---|
| P3-D01 | Exactly four content types: Anime, Movies & Series (default), Manga, Novels. `ContentType` is persisted by enum name; invalid or missing values fall back to Movies & Series. `ContentMode` stays as a typedef for older imports. | `D-TOK-31`; the user removed Songs and Visuals from v1. | Add a type only with a new locked decision and a migration for stored values. |
| P3-D02 | The local catalogue has 24 original titles, six per type, with gradients and initials instead of third-party posters or logos. | R5 forbids copying third-party artwork; no licensed assets exist. | Replace entries in `mock_catalogue.dart` when an approved `ASSET_INDEX` set exists. |
| P3-D03 | Switching the type rebuilds Home (hero, rows), My List, Watch List and Search from the selected type's fixtures. The switch is persisted and does not reset library or history. | User requirement that the type changes the whole app content. | Change `MockHomeRepository.forType` and the type filters in the library/search screens. |
| P3-D04 | Search is scoped to the active type by default. A visible `All types` toggle runs Universal Search, groups results by the four types and never changes the app-wide selection. | `C-22` locked by `D-TOK-31`; user requirement. | Change the toggle copy and grouping in `search_screen.dart`. |
| P3-D05 | Recent searches are local, deduplicated and capped at eight; `Clear all` empties them. Voice search is a permission-explanation sheet, not a microphone capture. | S05 local-history scope; no microphone permission or service exists in Phase 3. | Wire real speech input in a later phase; raise the cap in `app_settings.dart`. |
| P3-D06 | Library statuses are Watching, Plan to watch, Completed, On hold and Dropped, persisted by enum name. My List keeps an All tab plus the four type tabs, inline search, multi-select edit mode and delete-to-Recycle-Bin. | S06 (CHANGED) plus the user's All-tab decision; `C-20` recycle bin. | Add a status only with a spec change and a stored-value migration. |
| P3-D07 | The demo library is seeded once behind a persisted flag; a user-cleared library stays cleared. Seeding notifies after the first frame to avoid notifying during build. | The seeded fixtures make the phase demonstrable without pretending to be user data. | Remove the seed call or reset the flag in `app_settings.dart`. |
| P3-D08 | History is local, grouped by Today / Yesterday / date, deduplicated per title, and suppressed while Incognito is on. There is no account sync. | S08; sync is deferred by `D-TOK-16`. | Add the sync store in Phase 7. |
| P3-D09 | Schedule uses a local week strip and day list with All/Mine filtering. Reminders are local toggles and are not delivered notifications. | S09; notification delivery is a later phase. | Wire scheduling and delivery in the notifications phase. |
| P3-D10 | Title detail uses local metadata only. Play saves a local history position and explains that playback is Phase 9. Auto Resolve, sources, comments, tokens and Premium are absent, not simulated. | Phase 3 scope; hard rule against building deferred features early. | Wire playback in Phase 9, comments in Phase 5 and token UI in Phase 6. |
| P3-D11 | The trailer is a local placeholder surface. Readers and the trailer stay in the portrait shell because `C-36` (orientation) is OPEN; no orientation lock or landscape layout is invented. | `C-36` has no product decision; S30/S34/S35 have no visual reference. | Implement fullscreen landscape after `C-36` is decided. |
| P3-D12 | Manga and novel readers use local sample content, save progress locally, and expose only the reader controls the app actually implements (page slider, chapter paging, font size, line height, theme). | S34/S35 plus S47; no visual reference exists for the reader surfaces. | Replace sample content and add controls when the reader spec is extended. |
| P3-D13 | Chapter downloads are a local state shell (queued, active, paused, completed, failed fixtures). No network download, filesystem permission, free-space query or background task is performed. | S07/S36 Phase 3 scope; downloads are Phase 9. | Wire the download engine and storage checks in Phase 9. |
| P3-D14 | S54 local backup is a schema-1 JSON envelope stored in SharedPreferences. It contains library, history, recent searches, content type and safe theme settings; it never contains tokens. Restore validates the schema and confirms before replacing data. | S54 local half; user rule forbids secrets and network. | Raise the schema and add fields with a migration; add file export/import later. |
| P3-D15 | Onboarding is the guest path only: three intro pages, Skip, and a Google button that explains sign-in is a later phase and makes no request. Finishing routes to Who’s watching. | S02 Phase 3 scope; Google auth is Phase 6/7. | Wire real sign-in and guest-data merge in the account phase. |
| P3-D16 | Who’s watching keeps the R8 override from Step 1: three tiles in one row (You, Kids, Add), avatar 96, title 36, adaptive 8–32 gap, pill height 48. The reference shows two profiles with Add below; the user instruction wins. | R8; `TUNE_LOG.md` records old/new/kit values. | Revert to kit values (avatar 72, title 32, gap 16) by removing the override tokens. |
| P3-D17 | Screens with no visual reference (S02, S30, S34, S35, S83) follow the spec and kit only. The index marks them “no visual reference”; no look is invented from another screen. | R4. | Add frames to `visual_ref` and update `BY_SCREEN.md`/`GAPS.md`. |
| P3-D18 | Phase 3 uses the kit geometry tokens added to `app_theme.dart` (page inset 28, poster 106.7×163.8, gap 14.5, radius 12.2, rail title 22, See All 13, continue title 17). Grid cards use a 0.47 aspect ratio and status pills ellipsize instead of overflowing. | R2: measured values locate kit tokens; kit wins numbers. | Change `app_theme.dart` only. |
| P3-D19 | Home and detail push screens that need fixture arguments (`S11`, `S12`, `S29`, `S30`, `S34`, `S35`, `S36`) directly with `MaterialPageRoute`; the route catalogue still records their implemented flags. Parameterless routes keep using `screenFor`. | The route catalogue cannot carry typed fixture arguments. | Introduce a typed router when deep links arrive. |
| P3-D20 | The My List dock tab opens S06 and the Profile gear opens Settings; Profile still opens Who’s watching. The four-tab dock remains Home, My List, Sources, Profile. | Phase 2.2 shell decision; user instruction. | Change `dockTabInfos` and the Profile actions. |
| P3-D21 | The About screen shows `BuildInfo.phase`, version and a build stamp. The stamp is updated immediately before the final debug build to prove binary freshness. | Earlier APKs had identical byte sizes; the user requires freshness proof. | Update `lib/core/build_info.dart` before each build. |
| P3-D22 | Phase 3 tests run at 390×844 logical pixels while the reference device is about 360×752 dp; comparisons use proportions, not raw pixels. | R3 and the existing harness. | Add a 360×752 golden set when goldens are reliable. |
| P3-D23 | Songs and Visuals are absent from the switcher, drawer, search, library filters and notification categories. They are removed, not hidden behind a “coming later” row. | `D-TOK-31`; the user removed them from v1. | Restore only with a new locked decision. |
| P3-D24 | No network, Firebase, backend, login, secret, keystore, cloud backup, sync, account deletion/export, chat or shared watchlist is added. Service rows stay gates. | Phase 3 hard rules and `D-TOK-16`. | Implement in the owning later phase. |

## R9 conflicts recorded during Phase 3

| Conflict | Screenshot / spec difference | Resolution | Where recorded |
|---|---|---|---|
| Four dock tabs vs the five-tab kit/spec | The old app shows four tabs plus a separate round menu button; the kit/spec text lists five protected tabs. | Screenshots win the look; the user decision fixes four tabs. | `00_DECISIONS_LOCKED.md` (Phase 2.2), `05_CONFLICTS.md` C-01 |
| Four content types vs five/seven-type text | Screenshots include Songs and Visuals; the user removed them. | Four types; `D-TOK-31`. | `00_DECISIONS_LOCKED.md`, `05_CONFLICTS.md` C-22/C-25/C-26/C-37 |
| My List All tab | Kit has status/category tabs including a combined view; earlier vision text had no All tab. | All tab kept (user decision). | `05_CONFLICTS.md` C-14 |
| S37 layout and size | Reference shows two profiles with Add below; the app shows three tiles in one row and larger type. | R8 user override, logged with old and kit values. | `TUNE_LOG.md` |
| Reader/trailer orientation | Screenshots have landscape player frames but no reader frames; `C-36` is open. | Portrait-only for now; no invented landscape. | This file (P3-D11), `05_CONFLICTS.md` C-36 |

## Known deviations

- S37 uses the R8 override, not the reference proportions.
- S02, S30, S34, S35 and S83 have no visual reference.
- Third-party posters, logos and portraits are replaced by original gradients and initials.
- The visual index is a first pass; Medium-confidence frames have not all been opened at full size.
- `11_ZANGETSU_PRIORITY_DECISIONS.md` was referenced by the user but is absent; Phase 3 proceeds
  from the locked decisions and screen specs.
