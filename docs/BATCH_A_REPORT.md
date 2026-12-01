# Batch A — final report

**Date:** 1 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A_FINAL.md\TASK_ MOVEXA BATCH A FINAL_ fix the 3 de.txt`
**Scope:** STEP 0 fixes, STEP 1 plan/spec, STEP 2 CR-25–CR-34, STEP 3 device checks, STEP 4 report/handoff.
**Code state:** `41598d7` (`batch A: scan cleanups`), clean working tree apart from captures/build logs.
**Quality gates:** `flutter analyze` 0 issues; `flutter test` **206 passed**; debug APK built.

## Status by change request

Status is implementation + available device evidence. “UNVERIFIED-ON-DEVICE” means the code and widget tests are complete but the visual/device check was not captured before the phone dropped off USB.

| CR | Status | Evidence | Visual reference | Deviations |
|---|---|---|---|---|
| CR-25 launch V2 | DONE | `batch_a_m1_test.dart` timing/sequence/reduce-motion/warm-resume tests; 477-frame `launch.mp4` + contact sheets show split X, glow, hold, zoom, Who's watching | Kit launch mark and X asset | System-splash X was not captured (black frames); animation itself captured. BA-D08/D09 |
| CR-26 Who's watching | DONE | `batch_a_m1_test.dart`; `ui_whos_watching.xml` measures 12 dp title gap, 42.3 dp You/Add gap, glass Login pill, saved avatar/name | CR-26 reference | Background rotation not sampled in the 8 s clip; manual look by user. BA-D10–D12 |
| CR-27 streaming services | DONE | `batch_a_m2_test.dart`; device Movies & Series Home shows the Streaming services row and neutral N/P/D/J/H tiles before rails; Anime Home hides it | CR-27 reference and S52/S91 specs | Provider page/See All not opened on device; widget-tested. BA-D15/D17 |
| CR-28 local progress | PARTIAL | `batch_a_m2_test.dart` covers store, 5–95 % scoping, resume, long-press remove, Kids Mode, type tests; My List shows 68 % for Midnight Transit | CR-28 reference | Home showed no Continue row because the 68 % came from a legacy history row; the new progress store is written on the next resume/play. Continue-row device capture is missing. |
| CR-29 rails, Customise Home, See All | PARTIAL | `batch_a_m2_test.dart` + `phase4_m2_test.dart`: exactly nine rails/type, names, show/hide/reorder, shared filters/chips/reset/empty, model fields | CR-29 reference | Device: Anime end shows “Anime Movies”/“Recommended For You”; full nine-rail count and Customise Home not measured. |
| CR-30 content language | DONE | `batch_a_m2_test.dart`; device first-launch sheet shows searchable common languages, native names, Skip, English selected and persisted; badges/title suffix visible on Home | CR-30 reference | Sheet appeared on first Home entry, not over the splash. BA-D14/D18 |
| CR-31 profile lift | UNVERIFIED-ON-DEVICE | `batch_a_m3_test.dart` asserts 5 % lift and unchanged banner at 390×844 and 360×640 | S38/CR-31 reference | User reported a manual look; no capture. BA-D19 |
| CR-32 design system | UNVERIFIED-ON-DEVICE | `docs/DESIGN_AUDIT.md`; shared scaffold/header/tile/card/chip/sheet/dialog/state widgets; animation and reduce-motion tests | Kit + DESIGN_AUDIT | Look is manual; no per-screen capture. BA-D25/D26 |
| CR-33 appearance | UNVERIFIED-ON-DEVICE | `batch_a_m3_test.dart`: 24 accents, HSV/hex, gradient, palettes/contrast, surfaces, corners, glass, text scale/density, fonts, badge accent, persistence/reset | CR-33 reference | Light-theme legibility and live preview not captured on device. BA-D20–D24/D37 |
| CR-34 Settings | UNVERIFIED-ON-DEVICE | `batch_a_m4_test.dart`: search, icons/descriptions/previews, section + all reset scope, persistence, “wired later” rows | CR-34 reference | Device Settings not opened. BA-D27–D30 |

## Status by new surface

| Surface | Status | Evidence | Visual reference | Deviations |
|---|---|---|---|---|
| S14 Notifications inbox | DONE | Device: fixture banner, Today/Yesterday groups, Mark all read, Clear inbox confirmation, empty state, Restore samples; widget deep link/reset persistence | S14 spec | Push delivery intentionally absent. BA-D31 |
| S80 Privacy Centre | UNVERIFIED-ON-DEVICE | `batch_a_m5_test.dart`: incognito, clear history/searches, cache/app-lock “wired later”, deferred account export/delete, no analytics | S80 spec | Implemented/tested; not opened on the phone. BA-D32 |
| S84 Import / export | UNVERIFIED-ON-DEVICE | `batch_a_m5_test.dart`: schema-2 parse/errors, preview, additive merge, explicit replace, empty blocked, UI create/validate | S84 spec | Implemented/tested; not opened on the phone. BA-D33 |
| S74 Tokens & Premium | UNVERIFIED-ON-DEVICE | `batch_a_m5_test.dart`: DEV banner, guest gate, signed-in/premium/offline scenarios, paging/filtering, no purchase/price | S74 spec | DEV-only mock; real wallet deferred. BA-D34 |
| S52 Streaming services grid | UNVERIFIED-ON-DEVICE | `batch_a_m2_test.dart` covers the grid and gating; Home row measured on device | S52 spec | Grid itself not opened. |
| S91 Provider page | UNVERIFIED-ON-DEVICE | `batch_a_m2_test.dart` covers type chips, filters, new releases/more, empty state | S91 spec | Not opened on the phone. |
| First-launch language sheet | DONE | Device capture `home.png`; `batch_a_m2_test.dart` covers once-only, Skip, search, native names | CR-30 reference | Skip is above the list. BA-D14 |

## Performance

Profile APK, Samsung SM-A217F, 60 Hz, budget 16.67 ms. `MOVEXA_FRAMES` summary windows.

| Surface | Frames | Build p50/p90/p99 | Raster p50/p90/p99 | Total p50/p90/p99 | Janky % | Worst ms | PSS |
|---|---|---|---|---|---|---|---|
| Home scroll | 304 | 1.32 / 15.67 / 37.68 | 12.28 / 18.55 / 25.43 | 15.21 / 34.96 / 52.27 | 43.4 % | 62.09 | 149,909 KB |
| My List scroll | 305 | 2.24 / 17.10 / 35.15 | 12.42 / 19.79 / 24.76 | 15.94 / 35.61 / 50.03 | 45.6 % | 70.32 | 150,046 KB |
| S14 inbox | 28 | 4.91 / 41.87 / 47.99 | 6.64 / 8.96 / 16.06 | 14.27 / 49.42 / 65.22 | 39.3 % | 65.22 | — |
| Home/route settle | 300 | 2.95 / 20.95 / 34.20 | 12.82 / 20.17 / 24.48 | 18.63 / 36.56 / 47.90 | 57.0 % | 51.24 | 149,909 KB |

Worst three measured surfaces: **Home/route settle 57.0 %**, **My List 45.6 %**, **Home scroll 43.4 %** (S14 39.3 %). Release comparison and the remaining heavy screens are **BLOCKED** (USB disconnect); no release jank number is claimed.

## APKs

| APK | Bytes | SHA-256 |
|---|---|---|
| `build\app\outputs\flutter-apk\app-profile.apk` | 110,299,358 | `04D079AF12BD782C010D2BE400B844F2B8CEBBF7A93ACBC1CE105410AE0049CB` |
| `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` | 30,714,742 | `809D8DC871CE4FA75C3D8739CB5C32C21EC72D04AC763359BE1867E11B18B641` |
| `build\app\outputs\flutter-apk\app-debug.apk` | 177,523,153 | `3F08CFEBB418495885F2CB6B878091BDCD47C2E853473ECCAD6BFDD7B38D5B85` |

`MOVEXA_FRAMES` is present in the profile `libapp.so` and absent from the arm64 release `libapp.so`. The profile/release APKs use `--build-number 100` (BA-D36); debug is the normal build.

## Scans

| Scan | Result |
|---|---|
| Secrets | None. `AppConfig` values are `REPLACE_ME` placeholders; no tokens or passwords in source. |
| Firebase | No Firebase dependency or config. |
| Keystores / `key.properties` | None in the repo; `C:\MOVEXA_KEYS` untouched; debug signing only. |
| Network calls | No `package:http`, `HttpClient`, `WebSocket` or URLs in `lib/`. `dart:io` is used only for local profile images. The manifest keeps `INTERNET` for future services but no request is made. |
| Raw hex / font sizes outside the theme | 0 after BA-D37 (`AppColors.glassTintPresets`, `AppText.tagline`, `AppText.tileCaption`, `Color.fromARGB`). |
| Deferred features visible | Only labelled deferred rows (Login “Not configured”, S74 DEV-only, S80 account export/delete deferred, Sources placeholder). No Chat, Cast, Visual/Songs, real Premium, cloud or tracker UI. |
| Reference artwork / brand logos | No new official brand logos; provider tiles are neutral initials; backgrounds come from `user_assets` and are bundled, not copied. |

## Not built / deferred (unchanged)

Chat, shared watchlists, account deletion/export, real-money Premium, Visual/Songs, provider/extension/source system, cloud sync, Supabase, Google login, Discord, AniList, TV pairing, Cast, Senpai roaming. Login stays “Not configured”; Sources stays a placeholder.

## Blocked

1. Device-only checks after the USB drop: S80/S84/S74/S52/S91, provider/filter/See All, Light theme, Reset all, banner/lift look, gallery pickers, release install and release performance.
2. Cleanup of `/sdcard/MOVEXA_TEST/`.
3. System-splash X capture and Who's watching background rotation sample.

The user has manually checked the running app; this report does not invent per-screen results beyond the captures listed in `docs/BATCH_A_DEVICE_CHECKS.md`.
