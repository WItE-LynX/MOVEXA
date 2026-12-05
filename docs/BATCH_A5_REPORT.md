# Batch A5 — report

**Date:** 6 December 2026
**Product:** MOVEXA `com.lynxd.movexa`, Flutter/Android.
**Scope:** CR-71 (fully free) and CR-72 (Sources shell + streaming restore).
**Stop point:** A5 close-out. Batch B is not started.

## 1. Outcome

MOVEXA is fully free. There is no token balance, token ledger, Premium tier, subscription, paid
gate, rewarded ad, invite, daily reward, redeem surface, token price or lock anywhere in the app,
settings, strings, tests, active specs or assets. All 143 companions are included and can be
summoned; Osage-chan remains the default. Old local token keys are dropped by a safe migration.

The Tokens dock tab is gone. The dock is **Home, My List, Sources, Profile** plus the separate
round section switcher. Sources (S16) is a glass visual shell with a “Sources” header, filter/sort
and search actions, Streaming/Manga/Novel tabs, a “Search sources” field, a PINNED section header
and the empty state **“No sources yet” / “More ways to add your own sources are coming.”**
No installer, repository, extension, scraper, resolver, catalogue, auto-update, remote code or
local video picker/player exists in this batch.

Streaming services are restored exactly for **Movies & Series**, browsing-only: the Home row in
its pre-CR-56 position above Continue and outside the nine content rails, See All with
**“Browsing only. Titles still play through your own source”**, S52 settings page, S91 provider
pages, Customise Home entry, routes and settings. Provider catalogues are local samples and carry
a `SAMPLE` pill only in debug builds (profile/release exclude it). Logos are the 94 user-provided
files plus `manifest.json`; providers without a file keep the neutral initial tile.

## 2. What changed

| Area | Change |
|---|---|
| Tokens/Premium | Deleted `TokenService` and S74 screen; removed tab, badge, routes, Profile/Settings/onboarding/pair-TV/preferences/menu rows, prices, locks, reward and redeem copy |
| Companions | All 143 free; Osage-chan default; generator emits Default/Included with no price; 2,422 frames / 53,547,587 B unchanged |
| Migration | `_dropRetiredTokenKeys()` removes retired local keys once; backup/restore ignores absent/unknown keys |
| Dock | Home, My List, Sources, Profile plus round switcher; no Tokens tab or badge |
| Sources | S16 shell and empty state; filter sheet (All sources / Pinned only); no installation or media |
| Streaming | Home row, See All, S52, S91, Customise Home, settings, logos and tests restored from `archive-streaming-services-2026-12-04`; Movies & Series only |
| Sample data | Local provider catalogues; debug/profile `SAMPLE` `MetaPill` key `provider-sample-badge`; absent in release |
| Specs | CR-71/72, D-TOK-68–72, S74/economy archived, S16/S52/S91 status, active-spec paid gates purged; 91 files / 82 active / 9 archived |
| Docs | Archive records, asset provenance, A5 state/plan/decisions/trace/report/device checks, Batch B notes |

## 3. Verification

| Gate | Result |
|---|---|
| `flutter analyze` | 0 issues |
| `flutter test` | **405 passed** |
| Companion packages | **143 / 2,422 frames / 53,547,587 B / 0 mismatched** |
| Paid-surface scan | 0 token/Premium hits in code/tests; only official provider names “ITVX Premium”, “Paramount+ Premium” and “YouTube Premium” |
| Ad/payment SDK | none |
| Secrets/keystores | none in tree; `C:\MOVEXA_KEYS` untouched |
| Network allowlist | unchanged; AniList still disabled |
| Sources install/remote code | none |
| APKs | profile + split-per-ABI release built, hashes recorded below |
| Device pass | see `docs\BATCH_A5_DEVICE_CHECKS.md` |

## 4. Owner overrides recorded

- A4's streaming removal (CR-56) is reversed by CR-72 at the owner's request.
- The local-video picker/player portion of the original CR-72 scope is deferred/overridden for A5;
  Sources has no local-media shelf.
- The archived logos are accepted because the archive zip is an allowed source; they are indexed
  as user-provided. No official logo was drawn or recoloured.
- Official provider names containing “Premium” (ITVX Premium, Paramount+ Premium, YouTube Premium)
  stay as provider names; they are not MOVEXA entitlements.

## 5. Deferred to Batch B (not started)

Source installation/repositories, local media playback, accounts/sync, comments backend and
moderation, notification delivery, real provider metadata, and Manga/Novel sources. See
`docs\BATCH_B_NOTES.md` for guardrails.

## 6. Builds and device evidence

| APK | Bytes | SHA-256 |
|---|---:|---|
| `app-profile.apk` | 176,278,677 | `C0562219CD4F2257F4A28A07EEB036B147C150000BAEE080AA04814D0D8A3F97` |
| `app-arm64-v8a-release.apk` | 93,921,241 | `0B6010225D7CF9F4865875A3E2FF0F6645ED43EEF00105B542DD35E1F5B90222` |
| `app-armeabi-v7a-release.apk` | 91,514,097 | `AC4D00963763016FF6B6CA5485E27B19C36DEF0262801F62B283BDC14A0B051B` |
| `app-x86_64-release.apk` | 95,444,597 | `D504F2DB25D438291898964F0F46580C452DB1CF724E15460402ACB1864DAF22` |

The profile APK was installed with `adb install -r -d` (the phone held a higher test
`versionCode`; no data was cleared) and exercised on the Samsung SM-A217F. Eleven checks passed:
Who's watching, Home row position/scope, dock order/glass, Sources header/actions/tabs/search/
PINNED/empty state, Manga/Novel, no-match search, filter sheet, See All copy, provider page,
Profile free surface, and all-143 companions free; no crash or ANR appeared in `logcat`.

Four checks are partial: release install, SAMPLE-pill visual on a debug build, Settings capture and
the reduce-motion/Performance-mode toggles. They were cut short when the USB device disconnected
after the profile-menu check; source and widget-test evidence covers them, and the gap list is in
`docs\BATCH_A5_DEVICE_CHECKS.md`. The release APK was built and hashed but not installed.

Captures are in `D:\MOVEXA\visual_ref\verify\` and are not committed (per the standing rule that
`build_logs\` and captures stay out of git).
