# Phase 4.1 report - phone-test fixes, Profile rework, My List polish

**Date:** 29 November 2026
**Scope:** CR-15 to CR-24 (M1-M6). Phase 5 was not started.
**Build stamp in the APKs:** `Phase 4.1` / `2026-11-29 13:24 | ef32c3e`

---

## 1. Result at a glance

| Item | Result |
|---|---|
| `flutter pub get` | Green |
| `flutter analyze` | **0 issues** (`build_logs/phase41_final_analyze.log`) |
| `flutter test` | **126 tests, all passed** in 1:38 (`build_logs/phase41_final_test.log`) |
| Debug APK | Green, 159,350,312 B, clean build |
| Profile APK | Green, 82,988,081 B |
| Release split-per-ABI | Green, 3 APKs (arm64 26,207,650 B; armv7 23,685,810 B; x86_64 27,665,470 B) |
| Release `--analyze-size` (arm64) | Green, 26,462,694 B; JSON at `C:\Users\ACER\.flutter-devtools\apk-code-size-analysis_01.json` |
| Device verification (CR-24) | **UNVERIFIED-ON-DEVICE** - no Android device or emulator attached |
| Secrets / Firebase / keystores | None; release falls back to debug signing |
| Raw hex / font sizes outside theme | None |
| Assets copied from `visual_ref` | None (0 assets added since Phase 4) |

The detailed performance and size evidence is in
`docs/PERFORMANCE_AND_SIZE_REPORT.md`.

## 2. Commits

| Milestone | Commit | Summary |
|---|---|---|
| M0 | `64ff4ad` | Phase 4.1 spec: CR-15..CR-24, S90, locked decisions |
| M1 | `3fe0769` | Cold-start gate and Profile tab shell (CR-15/16) |
| M2 | `7bc0182` | Profile dashboard and Edit profile (CR-17/18) |
| M3 | `9314eba` | Hero zoom and see-through dock glass (CR-19/20) |
| M4 | `e7fcbfe` | My List visual polish (CR-21) |
| M5 | `0efd6d1` | Performance mode, decode limits, APK audit (CR-22/23) |
| Fix | `ef32c3e` | Hero rebuild scope and theme tokens (CR-22 follow-up) |
| M6 | this commit | Final verification, reports, APK builds |

The APK stamp names `ef32c3e`, the last commit that changes app code.

## 3. CR status

| CR | Status | Evidence |
|---|---|---|
| CR-15 Launch flow | **DONE (code + tests)**; device UNVERIFIED | `startup_test.dart` "the app root boots splash, then Who's watching, then the shell"; splash X tests; `navigation_test.dart` splash -> Who's watching -> shell. The launch sequence is driven through `MovexaApp`, the same root `main()` mounts, because `main()` calls `SystemChrome.setPreferredOrientations` and hangs widget tests. |
| CR-16 Who's watching routing | **DONE (code + tests)** | `navigation_test.dart`: Profile tab is the dashboard; the username pill opens S37; back cancels; selecting from the pill returns to Profile; launch selection opens Home. |
| CR-17 Profile tab | **DONE (code + tests)**; visual UNVERIFIED | `phase41_m2_test.dart` "S38 shows live profile stats and the Kids badge", "S38 name opens S90 and saved values return"; cover, avatar, pill, three-dot menu, stats, Settings moved into the menu. |
| CR-18 Edit profile | **DONE (code + tests)**; picker UNVERIFIED-ON-DEVICE | `phase41_m2_test.dart`: 24/160 counters, empty-name validation, Save disabled until changed, discard confirmation, Kids Mode save, gallery picker injection, 512/1440/q85 downscale constants, safe file deletion; Kids Mode filters Home, My List, search, detail deep links, credits and Recycle Bin. |
| CR-19 Hero 0.50 | **DONE (layout tests)**; screenshot UNVERIFIED | `phase41_m3_test.dart` "CR-19 hero is exactly half the screen at both phone sizes" at 1080x2256 and 720x1600; `ClipRect` + 1.12 zoom + parallax. |
| CR-20 Dock glass | **DONE (code + tests)**; on-device tint UNVERIFIED | `phase41_m3_test.dart` tint/blur band, one blur per dock surface, Appearance Off persists. Final numbers logged in `docs/TUNE_LOG.md`. |
| CR-21 My List polish | **DONE (code + tests)**; visual UNVERIFIED | `phase41_m4_test.dart`; data/filter/sort behavior tests unchanged and green. |
| CR-22 Performance | **PARTIAL** - code fixes and mode DONE; device before/after **UNVERIFIED-ON-DEVICE** | `phase41_m5_test.dart` 4/4: mode persistence/export/import/reset, blur halving, ambient motion gating. No gfxinfo/meminfo numbers because no device. |
| CR-23 APK size | **DONE** | 27,740,439 B of zip holes found; clean rebuild 159,350,312 B; assets proven present; release split and analyze-size built. See `docs/PERFORMANCE_AND_SIZE_REPORT.md`. |
| CR-24 Device verification | **UNVERIFIED-ON-DEVICE** | `adb devices` empty; `flutter devices` only Windows/Chrome/Edge; no emulator binary. |

## 4. What changed

### M1 - launch and Profile tab
- Cold start always shows the X splash animation and Who's watching, even with
  a profile already selected; warm resume skips them.
- Profile tab is a dashboard (S38), not the picker. The username pill opens
  Who's watching and returns to Profile; the back arrow cancels.
- Settings is reached from the Profile three-dot menu, not a gear on the tab.

### M2 - Profile dashboard and Edit profile
- Cover banner just under half the height with a misty placeholder, accent ring,
  glass stat cards, count-up and entrance motion.
- S90 Edit profile: gallery avatar/cover, name 1-24, bio 160, Kids Mode, gated
  Profile lock; Save only when changed, discard confirmation, local JPEG q85
  copies, no upload.
- Adult flag on the mock model; Kids Mode hides flagged titles everywhere.

### M3 - hero and glass
- Hero starts at the screen top, exactly 0.50 height, `BoxFit.cover` with 12%
  zoom and parallax.
- Dock/hamburger glass: 31% tint, blur 14, 1 px 16% white border, top highlight
  and shadow; one blur per surface in a `RepaintBoundary`.
- Glass intensity 0-140%; Off is a 30% tinted surface with no blur.

### M4 - My List
- Glass header pill, measured sliding type/status indicator, poster scrim,
  badges, progress ring, 500 ms staggered entrance, 220 ms skeleton gate,
  designed empty states and a glass sort sheet. Behaviour and data flow are
  unchanged.

### M5 - performance and size
- `PerformanceMode` Auto/On/Off in Settings > Appearance. On halves dock,
  hamburger, section-popup and sheet blur (14 -> 7), stops the hero timer and
  parallax, S38 banner motion, My List entrance/skeleton and Ken Burns/shimmer.
- `cacheWidth` on profile cover/avatar decode.
- Hero carousel rebuild scope fixed: only the artwork listens to the page
  controller, not the whole PageView (`ef32c3e`).
- APK size audit and clean rebuild.

### M6 - verification and reports
- Final analyze/test/builds, scans, this report, the performance/size report,
  and the APK inventory below.

## 5. APK inventory

| APK | Bytes | LastWriteTime | SHA-256 |
|---|---:|---|---|
| `build\app\outputs\flutter-apk\app-debug.apk` | 159,350,312 | 2026-11-29 13:23:40 | `3B1186B38474D38A234518C1066F8C790ABCA77A7C815EC8E6964D4419BFA385` |
| `build\app\outputs\flutter-apk\app-profile.apk` | 82,988,081 | 2026-11-29 13:32:39 | `C3279828E730AC964FB696E1F7C508E05084502FB23606025A0CDACF607556E0` |
| `build\app\outputs\flutter-apk\app-arm64-v8a-release.apk` | 26,207,650 | 2026-11-29 13:46:45 | `7D9E80D62808AB22A1F1F57374556C8004A65B85ADFB78FCDCBD9D827CDCD496` |
| `build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk` | 23,685,810 | 2026-11-29 13:46:45 | `363995EF9D5ED2CE99EA5A91228E118D1446E8204BCD11AB6BAA2BEE9136F932` |
| `build\app\outputs\flutter-apk\app-x86_64-release.apk` | 27,665,470 | 2026-11-29 13:46:45 | `88E9A59B4B1D788A31FE75701ED7880AA9F13F0978C3C1CC782436B1071A89BC` |
| `build\app\outputs\flutter-apk\app-release.apk` (arm64 analyze) | 26,462,694 | 2026-11-29 13:49:25 | `162AC9D6D380449EDB992D73AFB3C86B1D2B2C4A593027F44A518522E9BC9EFD` |

The debug APK was checked directly: `kernel_blob.bin` contains `Phase 4.1`,
`2026-11-29 13:24` and `ef32c3e` at offsets 53,243,807 / 53,243,895 /
53,243,914. The profile and release APKs are AOT and carry the same
`BuildInfo` constants.

## 6. Verification checklist (brief M6)

| Check | Result |
|---|---|
| `flutter analyze` 0 issues | PASS |
| `flutter test` all pass | PASS - 126/126 |
| Launch route sequence | PASS in widget tests through `MovexaApp` |
| Who's watching only at launch and via the Profile pill | PASS |
| Profile layout and stats counts | PASS |
| Edit profile 24/160 counters, validation, Save only on change | PASS |
| Kids Mode hides flagged titles everywhere | PASS |
| Cover/avatar copy and downscale | PASS (unit); picker UNVERIFIED-ON-DEVICE |
| Hero ratio 0.50 | PASS at both phone sizes |
| One backdrop filter for the dock | PASS |
| My List behaviour unchanged | PASS |
| Performance mode toggle | PASS |
| Build debug + profile APKs | PASS |
| APK path, bytes, time, SHA-256, build stamp | PASS (section 5) |
| No secrets | PASS - no `key.properties`, no tracked `.jks`/`.keystore` |
| No Firebase | PASS - no Firebase package or code |
| No network calls | PASS - no HTTP/WebSocket/socket client in `lib` |
| No raw hex or font sizes outside theme | PASS - 0 matches |
| No deferred features newly visible | PASS - 0 assets and no new deferred surface added in 4.1; existing local shells unchanged |
| Nothing copied from reference images | PASS - 0 assets added since Phase 4 |

Scan output: `build_logs/phase41_scans.txt`.

## 7. CR-24 device checklist

No Android device or emulator was authorised. `adb devices` returned an empty
list after `kill-server` / `start-server`; `flutter devices` listed only
Windows, Chrome and Edge. Nothing below was marked DONE.

| Capture / check | Result |
|---|---|
| Cold start: 8 s screenrecord, up to 12 frames | **UNVERIFIED-ON-DEVICE** |
| X splash zoom -> Who's watching | **UNVERIFIED-ON-DEVICE** (widget test passes) |
| Who's watching layout and profile selection | **UNVERIFIED-ON-DEVICE** (widget test passes) |
| Home top: hero edge at 50% | **UNVERIFIED-ON-DEVICE** (layout test passes) |
| Dock over a bright poster (tint/blur/border) | **UNVERIFIED-ON-DEVICE** (code/tests pass) |
| Profile tab (cover, stats, menu) | **UNVERIFIED-ON-DEVICE** (widget test passes) |
| Edit profile (counters, picker, Kids Mode, lock) | **UNVERIFIED-ON-DEVICE** (widget test passes) |
| My List (header, chips, cards, empty state) | **UNVERIFIED-ON-DEVICE** (widget test passes) |
| Profile-mode gfxinfo/meminfo before/after | **UNVERIFIED-ON-DEVICE** |

The profile APK is built and ready to install with:

```powershell
adb install -r build\app\outputs\flutter-apk\app-profile.apk
adb shell am start -n com.lynxd.movexa/.MainActivity
```

## 8. Known limitations and ASKs

### ASK list
- **Q-113:** keep the Profile lock gated (recommended) or build a local 4-digit
  PIN? The screen currently shows the gated info state; no PIN is stored.
- **Q-114:** confirm the stats definition: My List = every saved title;
  In progress = Watching; Completed = Completed, across all four types, with
  Kids Mode hidden titles excluded.
- **Q-115:** confirm that Settings moving into the Profile three-dot menu is
  accepted (no gear on the Profile tab).
- **Q-116:** the cover/avatar crop policy is not in the kit; centre-crop is
  used. Confirm or specify a crop UI.
- **Q-117:** CR-20's final tint/blur must be judged over bright and dark
  posters on a real phone. If it changes, `docs/TUNE_LOG.md` needs the old and
  new numbers.

### Limitations
- No device: all CR-22 numbers and all CR-24 captures are
  UNVERIFIED-ON-DEVICE.
- The hero launch test uses `MovexaApp` rather than `main()` because
  `main()` calls `SystemChrome.setPreferredOrientations`, which hangs widget
  tests. This is recorded in `docs/PHASE4_1_DECISIONS.md`.
- The APK stamp names `ef32c3e`; the M6 commit only adds docs, so the code
  identity does not change.

## 9. Screens that still have no visual reference

No reference at all: **S02 Onboarding, S30 Trailer, S34 Manga reader,
S35 Novel reader, S83 Recycle Bin, S88 Senpai**.

No direct reference (spec/kit only): **S89 Save sheet, S90 Edit profile**.

Partial reference (missing states): **S13 Lists hub, S36 Chapter downloads,
S37 Who's watching (one two-profile frame only), S38 Profile home (stats and
empty state missing), S54 Backup**.

`S38` and `S90` were built from the S38/S39 field language and the kit; no
look was copied from an unrelated screen.

## 10. Stop

Phase 4.1 ends here. Phase 5 was not started.
