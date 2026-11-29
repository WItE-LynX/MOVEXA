# Phase 4.1 - Performance and APK size report

**Date:** 29 November 2026
**Build stamp in the APKs:** `Phase 4.1` / `2026-11-29 13:24 | ef32c3e`
**Device caveat:** no Android device or emulator was authorised in this session.
Every on-device number below is therefore marked **UNVERIFIED-ON-DEVICE**, not
estimated or invented. The profile APK is built and ready to install.

---

## 1. Plain answers

### 1.1 Why the app felt laggy

Two separate causes, one build-related and one code-related.

**A. The phone test almost certainly ran the debug APK.** A Flutter debug build
is JIT-compiled and is meant for development, not for smoothness. The evidence
is in the package itself:

| Build | Bytes | Dart code payload |
|---|---:|---|
| debug | 159,350,312 | `kernel_blob.bin` 17,905,334 B compressed / 54,390,640 B raw |
| profile | 82,988,081 | AOT `libapp.so`, no kernel blob |
| release arm64 | 26,207,650 | AOT `libapp.so` 6,620,048 B |

The debug APK is 1.9x the profile APK and 6.1x the release arm64 APK, and its
Dart code is interpreted from a 54 MB kernel blob. The profile and release
builds cannot be compared with it. CR-22's numbers must come from the profile
APK; none were produced because no device is attached.

**B. Real code hotspots were found and fixed.** These are code facts, visible in
the diff, not guesses:

| # | Cause | Evidence before | Fix | Status |
|---|---|---|---|---|
| 1 | The whole hero `PageView` was wrapped in `AnimatedBuilder(controller)`, so every scroll tick rebuilt the PageView, all hero pages, the title, the gradients and the buttons. | `hero_carousel.dart` before `ef32c3e`; the builder returned `PageView.builder` and every `_HeroPage`. | Only each page's clipped artwork listens to the `PageController`; the text and button layers no longer rebuild during a swipe. Commit `ef32c3e`, 87 lines changed. | DONE (code + test) |
| 2 | Five backdrop-blur surfaces exist in the app: dock, hamburger, section popup, profile menu and glass sheet (not all on screen at once). Blur is a full-surface GPU pass and the most expensive effect in the shell. | `BackdropFilter(` in `shell_dock.dart` (x2), `section_switcher.dart`, `profile_home_screen.dart`, `app_sheet.dart`; sigma 14. | Each surface has exactly one blur in a `RepaintBoundary`. Performance mode On halves sigma to 7; Off removes it and keeps the tinted surface. | DONE (code + test) |
| 3 | Large-area motion: hero auto-rotation and parallax, S38 banner parallax/count-up/entrance, My List 500 ms staggered entrance and shimmer skeleton, Ken Burns. | `Timer.periodic(AppDurations.heroRotation)`, `listEntrance = 500 ms`, `SkeletonBox` shimmer. | Performance mode On stops the hero timer and parallax, the S38 banner motion, the My List entrance/skeleton and Ken Burns. Reduce motion still wins in every mode. | DONE (code + test) |
| 4 | Profile cover and avatar files were decoded at their stored size (1440 px and 512 px) even when drawn in a small circle or a phone-width banner. | `Image.file` without `cacheWidth` in `profile_home_screen.dart` and `edit_profile_screen.dart`. | `cacheWidth` clamps the cover to the physical screen width (320-1440 px) and the avatar to 96-512 px. Rotating backgrounds already used `ResizeImage`. | DONE (code + test) |
| 5 | Candidate: eager rails. | Checked: rails use `ListView.separated`; grids use `GridView.builder`; 6 lazy builders. | No change needed. | NOT A CAUSE |
| 6 | Candidate: whole-screen `setState` on every scroll tick for the dock collapse. | `_onScroll` only calls `setState` when `_topBarVisible` or `_dockCollapsed` actually changes. | No change needed. | NOT A CAUSE |

**Performance mode semantics (Settings > Appearance):**

| Mode | Blur | Hero timer / parallax | S38 banner motion | My List entrance / skeleton | Ken Burns / shimmer |
|---|---|---|---|---|---|
| Auto (default) | kit values (sigma 14) | on | on | on | on |
| On | sigma 7 (x0.5) | off | off | off | off |
| Off | kit values (sigma 14) | on | on | on | on |

Reduce motion overrides every "on" cell. The setting is persisted, exported and
imported with the other appearance preferences, and reset by Reset appearance.

### 1.2 Why the APK did not grow

The +3,957-byte Phase 3 -> Phase 4 result was **not a content measurement**.
The Phase 4 debug APK was an incremental package with large unused gaps
("zip holes") left by earlier builds. The new files were written into those
gaps, so the file stayed almost the same size.

Evidence from `build_logs/apk_audit_before.txt` (preserved APK
`build_logs/app-debug-incremental-before-clean.apk`):

| Measurement | Bytes |
|---|---:|
| Phase 3 debug APK | 185,083,669 |
| Phase 4 debug APK (incremental) | 185,087,626 |
| Difference | +3,957 |
| Sum of compressed entries in the Phase 4 APK | 157,347,187 |
| Unused space (zip holes) | **27,740,439** |
| Largest holes | 14,593,949 after `isolate_snapshot_data`; 11,504,198 after `resources.arsc`; 1,371,358 after `kernel_blob.bin` |

`185,087,626 - 27,740,439 = 157,347,187`, exactly the sum of the compressed
entries. The 4.3 MB of pictures and the new code were inside the APK; they were
packed into the holes rather than appended.

A clean rebuild removes the holes:

| Measurement | Phase 4 incremental | Phase 4.1 clean |
|---|---:|---:|
| File bytes | 185,087,626 | **159,350,312** |
| Entries | 631 | 603 |
| Sum of compressed entries | 157,347,187 | 159,154,892 |
| File overhead (headers + central directory) | 27,740,439 | **195,420** |
| Largest single gap | 14,593,949 | 14,281 |

So the real debug content is 159.15 MB, and Phase 4.1 added 1,807,705 B of
compressed content (mostly the larger debug kernel). The old 185 MB number was
27.7 MB of packaging waste, not app content.

### 1.3 Are the pictures, the X icon and the genre art in the APK?

Yes for the pictures and the launcher/X icon; genre art is intentionally not an
asset.

| Asset group | Entries | Compressed bytes | Proof |
|---|---:|---:|---|
| Profile backgrounds (`assets/backgrounds/profile/profile_01..20.jpg`) | 20 | 4,508,836 | listed individually in `build_logs/apk_audit_clean_debug.txt`; present in debug, profile and all release APKs |
| Brand logo (`assets/branding/logo.png`) | 1 | 84,002 | present in the debug and profile audits |
| Launcher / X icon set (`res/mipmap-*/ic_launcher*.png`, adaptive XML) | 22 | 133,571 | 1,300-27,856 B per file, all densities present in debug/profile; release resource names are shortened by `shrinkResources` |
| Bundled fonts | 3 | 1,850,117 debug / 1,781,648 release | Inter, Noto Sans Regular, Nunito Regular |
| Genre art | 0 | 0 | `AppColors.genreArtSets` paints it in code; no image files exist or are needed |

Nothing was missing from the build; no pubspec path needed fixing.

### 1.4 Release and profile sizes, with top contributors

`flutter build apk --release --split-per-abi` and
`flutter build apk --release --analyze-size --target-platform android-arm64`
were used. Flutter does not allow `--split-per-abi` and `--analyze-size` in the
same invocation (the analyzer requires one ABI), so the split build supplies the
shipping sizes and the arm64 analyze build supplies the breakdown.

| Artifact | Bytes | MiB | LastWriteTime | SHA-256 |
|---|---:|---:|---|---|
| `app-arm64-v8a-release.apk` | 26,207,650 | 25.0 | 2026-11-29 13:46:45 | `7D9E80D62808AB22A1F1F57374556C8004A65B85ADFB78FCDCBD9D827CDCD496` |
| `app-armeabi-v7a-release.apk` | 23,685,810 | 22.6 | 2026-11-29 13:46:45 | `363995EF9D5ED2CE99EA5A91228E118D1446E8204BCD11AB6BAA2BEE9136F932` |
| `app-x86_64-release.apk` | 27,665,470 | 26.4 | 2026-11-29 13:46:45 | `88E9A59B4B1D788A31FE75701ED7880AA9F13F0978C3C1CC782436B1071A89BC` |
| `app-release.apk` (arm64 analyze build) | 26,462,694 | 25.2 | 2026-11-29 13:49:25 | `162AC9D6D380449EDB992D73AFB3C86B1D2B2C4A593027F44A518522E9BC9EFD` |
| `app-profile.apk` | 82,988,081 | 79.1 | 2026-11-29 13:32:39 | `C3279828E730AC964FB696E1F7C508E05084502FB23606025A0CDACF607556E0` |
| `app-debug.apk` (clean) | 159,350,312 | 152.0 | 2026-11-29 13:23:40 | `3B1186B38474D38A234518C1066F8C790ABCA77A7C815EC8E6964D4419BFA385` |

**Release arm64 category table** (`build_logs/apk_audit_release_arm64.txt`):

| Category | Entries | Compressed bytes |
|---|---:|---:|
| `lib/arm64-v8a` (engine + AOT app) | 4 | 18,341,632 |
| profile backgrounds | 20 | 4,508,836 |
| bundled fonts | 3 | 1,781,648 |
| dex (R8) | 1 | 525,988 |
| flutter assets (manifest, shaders, etc.) | 24 | 460,325 |
| `res/` (resources, launcher icons) | 334 | 270,821 |
| other | 14 | 169,454 |
| Material icons font | 1 | 18,463 |
| `META-INF/` | 67 | 12,192 |
| **Sum of entries** | 468 | **26,089,359** |

**Top contributors in the release arm64 APK:**

1. `lib/arm64-v8a/libflutter.so` - 11,581,856 B (the Flutter engine).
2. `lib/arm64-v8a/libapp.so` - 6,620,048 B (the compiled app).
3. `assets/fonts/NotoSans-Regular.ttf` - 1,195,012 B.
4. `profile_01.jpg` - 657,091 B; the 20 backgrounds total 4,508,836 B.
5. `classes.dex` - 525,988 B (R8-minified).
6. `assets/fonts/Inter.ttf` - 458,971 B.
7. `Nunito-Regular.ttf` - 127,665 B.

The `--analyze-size` summary (arm64, decompressed Dart symbols) attributes
about 6 MB to Dart AOT symbols: `package:flutter` 3 MB, `package:movexa`
625 KB, `dart:mixin_deduplication` 326 KB, `dart:core` 270 KB, `dart:ui`
236 KB. The analyzer's APK total is 25.2 MB, consistent with the 25.0 MB split
arm64 APK; the small difference is extra ABI stubs and packaging in the
single-ABI analyze build.

### 1.5 Why the app is large, and what could shrink it

In plain words:

- **Every release APK carries a complete Flutter engine** (about 11.6 MB in
  arm64, 9-14 MB per ABI). That is the floor before any app code or artwork.
- **The app code is about 6.6 MB of AOT machine code** for arm64. The debug
  build is far larger because it ships the JIT kernel and three CPU
  architectures.
- **The 20 profile backgrounds are 4.5 MB of JPEG**, the single largest
  non-code item. They are already downscaled/compressed, but still dominate the
  asset budget.
- **Fonts add 1.8 MB.** Material icons are tree-shaken to 18 KB in release.
- The 25 MB arm64 APK is therefore normal for a Flutter app with this artwork.

What would shrink it further:

1. Ship an Android App Bundle (`.aab`) so Play delivers one ABI; the installed
   download is close to the 25 MB arm64 figure, not 79 MB.
2. Drop `x86_64` from release APKs; it is only useful for emulators.
3. Re-encode the 20 backgrounds as WebP or 1080-px JPEGs; 4.5 MB could fall to
   roughly 1.5-2.5 MB without a visible loss at phone size.
4. Subset or drop one of the two sans fonts (Inter + Noto Sans); keep one.
5. Keep `minifyEnabled`/`shrinkResources` and icon tree-shaking on (already on).
6. Do not ship the debug/profile APKs to testers; use release or `--profile`
   only for measurement.

### 1.6 On-device performance measurements (CR-22)

No device was attached: `adb devices` was empty after `kill-server` /
`start-server`, `flutter devices` listed only Windows, Chrome and Edge, and no
emulator binary is installed. The required gfxinfo/meminfo table is therefore:

| Scenario | Before (Phase 4 profile) | After (Phase 4.1 profile) |
|---|---|---|
| Home scroll - janky % / p90 / p99 | UNVERIFIED-ON-DEVICE | UNVERIFIED-ON-DEVICE |
| Home -> detail | UNVERIFIED-ON-DEVICE | UNVERIFIED-ON-DEVICE |
| My List scroll | UNVERIFIED-ON-DEVICE | UNVERIFIED-ON-DEVICE |
| Dock collapse | UNVERIFIED-ON-DEVICE | UNVERIFIED-ON-DEVICE |
| Who's watching rotation | UNVERIFIED-ON-DEVICE | UNVERIFIED-ON-DEVICE |
| Profile | UNVERIFIED-ON-DEVICE | UNVERIFIED-ON-DEVICE |
| Memory (PSS) | UNVERIFIED-ON-DEVICE | UNVERIFIED-ON-DEVICE |

When a device is authorised, the measurement sequence is:

```powershell
adb install -r build\app\outputs\flutter-apk\app-profile.apk
adb shell am start -n com.lynxd.movexa/.MainActivity
adb shell dumpsys gfxinfo com.lynxd.movexa reset
# exercise Home scroll, Home -> detail, My List, dock collapse, Who's watching, Profile
adb shell dumpsys gfxinfo com.lynxd.movexa
adb shell dumpsys meminfo com.lynxd.movexa
```

Repeat with Settings > Appearance > Performance mode On and Off. The profile
build is the only valid build for these numbers.

### 1.7 Evidence files

- `build_logs/apk_audit_before.txt` - incremental Phase 4 APK, 27.7 MB of holes.
- `build_logs/app-debug-incremental-before-clean.apk` - preserved 185,087,626 B APK.
- `build_logs/apk_audit_clean_debug.txt` - clean debug APK, holes gone.
- `build_logs/apk_audit_profile.txt` - profile APK categories and assets.
- `build_logs/apk_audit_release_arm64.txt` - release arm64 categories.
- `build_logs/build_debug_final.log`, `build_profile_final.log`,
  `build_release_split3.log`, `build_release_analyze.log` - build logs.
- `build_logs/apk_audit.py` - reproducible audit script.
