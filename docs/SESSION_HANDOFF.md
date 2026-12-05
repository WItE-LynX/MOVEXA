# MOVEXA — session handoff

**Updated:** 6 December 2026
**Task:** Batch A5 brief (conversation) plus the owner's live decisions.
**Project:** `D:\MOVEXA\app` (Flutter, Android, package `com.lynxd.movexa`)
**Batch:** A5 — CR-71 (fully free) and CR-72 (Sources shell + streaming restore), STEP 0–4.
**Stop reason:** A5 code, specs, builds and docs are complete and tagged. The device pass is
**11 PASS / 4 PARTIAL / 1 BLOCKED** — the phone disconnected before the release install and three
toggles. Batch B is **not started** (per task).

## Position

| Step | Status |
|---|---|
| STEP 0 baseline, backup, tags, archives | DONE — `2d198d8`, tag `batch-a5-start`; backup SHA-256 `1FEC2F130771802A0FE555E971A412CFAFF8F94A924E239139C5DC47AA3BAC44` |
| M1 CR-71 fully free | DONE — `a62fb79` |
| M2 CR-72 Sources + streaming restore | DONE — `a62fb79` |
| Specs, archives, register | DONE — `e74b35e`, `06501c5`, `9fbac17`, plus S91 SAMPLE note |
| STEP 3 builds + device pass | DONE/PARTIAL — APKs hashed; profile APK exercised; release install blocked by USB disconnect |
| STEP 4 trace/report/handoff | DONE — close-out commit, tag `batch-a5-complete` |
| Batch B | NOT STARTED |

## What changed

- **Fully free (CR-71).** No tokens, balance, ledger, Premium tier, subscription, paid gate,
  rewarded ad, invite, daily reward, redeem surface, token price or lock remains in the app,
  settings, strings, tests or assets. `TokenService` and the S74 screen are deleted; the dock no
  longer has a Tokens tab or badge; Profile no longer has “Premium subscription” or
  “Tokens & Premium”. All **143 companions are included**, Osage-chan stays default, and the
  companion packages are byte-identical. `_dropRetiredTokenKeys()` drops old local keys once;
  backup/restore ignores absent/unknown keys and never revives a balance.
- **Sources shell (CR-72).** Dock is **Home, My List, Sources, Profile** plus the separate round
  section switcher. S16 shows the glass “Sources” header, filter/sort and search actions,
  Streaming/Manga/Novel tabs, “Search sources”, a PINNED header and the empty state “No sources
  yet / More ways to add your own sources are coming.” There is **no** repository, provider,
  extension, installer, scraper, resolver, catalogue, auto-update, remote-code or local media
  feature in Sources.
- **Streaming restored.** Movies & Series only, browsing-only. The Home row sits above Continue and
  outside the nine content rails; See All says “Browsing only. Titles still play through your own
  source”; provider pages, Customise Home, settings, routes, strings, tests and specs are restored
  from `archive-streaming-services-2026-12-04`. Logos are the 94 user-provided PNGs plus
  `manifest.json`; five providers without a file use a neutral initial tile. Catalogues are local
  samples with a `SAMPLE` pill only in debug builds (`kDebugMode`); profile/release omit it.
- **Archive/provenance.** Token/Premium archive tag/branch `archive-tokens-premium-2026-12-06`;
  streaming archive tag/branch `archive-streaming-services-2026-12-04`. Restore steps are in
  `docs/ARCHIVED_FEATURES.md`; logo provenance is in `docs/ASSET_INDEX.md`. No official logo was
  drawn or recoloured. “Paramount+ Premium” is an official provider name, not an entitlement.
- **Specs.** CR-71/72, D-TOK-68–72, economy spec archived, S74 archived, S16/S52/S91 restored,
  S43/04 A5 addenda, and active screen specs purged of current paid gates. Counts remain
  91 spec files / 82 active / 9 archived.

## Quality gates

| Gate | Result |
|---|---|
| `flutter analyze` | **0 issues** (`build_logs\a5_final_analyze.txt`) |
| `flutter test` | **405 passed** (`build_logs\a5_final_tests.txt`) |
| Companion generator | **143 companions, 2,422 frames, 53,547,587 B, 0 missing/mismatched/extra** |
| Token/Premium scan | 0 paid-surface hits in code/tests; only official provider names “ITVX Premium”, “Paramount+ Premium” and “YouTube Premium” |
| Ad/payment SDK | none in `pubspec.yaml` |
| Secrets / keystores | none in tree; `C:\MOVEXA_KEYS` untouched; debug signing only |
| Network | allowlist unchanged (AniList + YouTube hosts); AniList still disabled |
| Sources install/remote code | none |
| Device | **11 PASS / 4 PARTIAL / 1 BLOCKED**; no crash/ANR in `logcat` |

## APKs

| APK | Bytes | SHA-256 |
|---|---:|---|
| `build\app\outputs\flutter-apk\app-profile.apk` | **176,278,677** | `C0562219CD4F2257F4A28A07EEB036B147C150000BAEE080AA04814D0D8A3F97` |
| `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` | **93,921,241** | `0B6010225D7CF9F4865875A3E2FF0F6645ED43EEF00105B542DD35E1F5B90222` |
| `build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk` | 91,514,097 | `AC4D00963763016FF6B6CA5485E27B19C36DEF0262801F62B283BDC14A0B051B` |
| `build\app\outputs\flutter-apk\app-x86_64-release.apk` | 95,444,597 | `D504F2DB25D438291898964F0F46580C452DB1CF724E15460402ACB1864DAF22` |

Built with `flutter build apk --profile` and `flutter build apk --release --split-per-abi`.
No keystore or `key.properties` was created.

## Device run

**Device:** Samsung SM-A217F `RZ8N824RNGF`, Android 12 / SDK 31, 720 × 1600 px, 280 dpi,
gesture navigation. The profile APK was installed with `adb install -r -d` because the phone held a
higher test `versionCode`; no uninstall, `pm clear` or data wipe was done.

Observed: Who's watching; Home with the streaming row and user-provided logos; four-icon dock plus
round switcher; Sources header/actions/tabs/search/PINNED/empty state; Manga and Novel switching;
no-match search; filter sheet; See All copy and neutral tiles; provider page; Profile with no token,
Premium or subscription surface; all 143 companions included. `logcat` had no MOVEXA FATAL or ANR.

Open gaps (documented in `docs\BATCH_A5_DEVICE_CHECKS.md`):

1. Install `app-arm64-v8a-release.apk` and confirm a provider page has no SAMPLE pill.
2. Photograph a debug build's provider page to see the SAMPLE pill (unit test covers it).
3. Capture Settings: no Tokens & Premium row; Services & trackers still opens Streaming services.
4. Toggle reduce motion and Performance mode; confirm Sources selection and the streaming row stay
   static/cheap, then clear `/sdcard/MOVEXA_TEST/`.

The USB device disconnected after the profile-menu check (24 % battery, 2.3 GB free) and did not
reconnect. Captures are in `D:\MOVEXA\visual_ref\verify\` and are not committed.

## What the user must provide or decide

1. **Batch B source system:** repositories, installation, remote code, threat model and moderation
   — deliberately absent from A5. Requires a new CR and explicit approval.
2. **Local media playback:** the picker/player half of the original CR-72 scope is deferred.
3. **Real provider metadata and catalogues**; current provider pages are local samples.
4. **Provider logo rights** for the user-provided set, and any replacement art.
5. **Accounts/sync, comments backend, notification delivery** and any real like/comment counts.
6. **Manga/Novel sources** (tabs are empty shells in A5).
7. Whether the dormant AniList code/copy/assets should be removed; live AniList stays off.
8. **YouTube embed privacy notice** before distribution, and companion art rights.

## Next session — exact steps

1. **Do not start Batch B** unless explicitly asked.
2. Confirm `RZ8N824RNGF` with `adb devices -l`.
3. Install `app-arm64-v8a-release.apk` with `adb install -r -d`; verify no SAMPLE pill on a provider
   page and no paid surface anywhere.
4. Capture Settings; confirm no Tokens & Premium row and that the streaming entry opens S52.
5. Toggle reduce motion and Performance mode; re-check Sources and the Home streaming row.
6. Clear `/sdcard/MOVEXA_TEST/`; keep captures out of git.
7. Update the four partial rows in `docs\BATCH_A5_DEVICE_CHECKS.md` and this handoff; commit.

## Key files

- `docs/BATCH_A5_STATE.md` — live state, commits, gates and device gaps.
- `docs/BATCH_A5_TRACE.md` — requirement-by-requirement record and commit trail.
- `docs/BATCH_A5_REPORT.md` — outcome, verification, overrides, APKs.
- `docs/BATCH_A5_DEVICE_CHECKS.md` — device checklist and exact evidence.
- `docs/BATCH_A5_DECISIONS.md` — A5-D01–A5-D14.
- `docs/BATCH_A5_PLAN.md` — milestones and verification plan.
- `docs/BATCH_B_NOTES.md` — deferred Batch B scope and guardrails.
- `docs/ARCHIVED_FEATURES.md` — token/streaming archive restore steps.
- `docs/ASSET_INDEX.md` — asset provenance, including the streaming logos.
- `lib/features/sources/sources_screen.dart` — Sources shell.
- `lib/features/settings/streaming_provider_screen.dart` — provider page with debug SAMPLE pill.
- `lib/core/settings/app_settings.dart` — `_dropRetiredTokenKeys()` migration.

## Rules that still apply

MOVEXA is fully free; no token, Premium, ad, billing or payment surface may be reintroduced.
Streaming is browsing-only and limited to Movies & Series; no provider, scraper, resolver, stream
extraction or remote-code installation. HTTPS allowlist only; no secrets, Firebase, keystores or
`key.properties`; `C:\MOVEXA_KEYS` is never touched. The kit and `user_assets` are read-only. The
143 companion packages must stay byte-identical. Reduce motion and Performance mode must be
respected. Never mark DONE without evidence. Captures and `build_logs\` stay out of git. Batch B is
not started.
