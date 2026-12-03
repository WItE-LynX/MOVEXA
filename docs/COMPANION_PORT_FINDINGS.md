# Companion port — findings and implementation note

Date: 3 December 2026
Scope: port the verified Godot companion behaviour into the existing Flutter app at
`D:\MOVEXA\app`, using the supplied 143 companion packages unchanged.

## 1. Audit result

- Source library: `D:\MOVEXA\user_assets\companions` — 143 package folders,
  143 JSON files, 21 clips per package, 2,466 source PNG frames.
- Runtime bundle: `assets/companions/<id>/frameNN.png` — 143 folders,
  **53,547,587 bytes**.
- Byte check against the read-only source: **0 missing, 0 mismatched, 0 extra**
  frames. Every bundled PNG is byte-identical to its source.
- `pubspec.yaml` declares all 143 runtime folders. `companion_seed.dart` contains
  all 143 ids in gallery order. The runtime already has the correct art; this port
  does not copy, rename, re-encode or regenerate any companion image.
- Blink metadata exists in only two packages: `hitori` (frames 1–6) and `dazai`
  (frames 1–3 and 34–36), 12 eye-box entries total. Gojo and the imported
  companions have no `frame_anim.eyes`; they must fall back to no blink overlay.
- Pose-label overrides exist in exactly two packages: `dazai`
  (`guitar` → Hum, `box` → Clone) and `gojo`
  (`guitar` → Energy, `box` → Clone). All other packages use the default labels.

## 2. Current implementation gaps

The existing `lib/features/companions` subsystem is a working base, but it does
not yet match the verified behaviour:

1. Long press changes to a random reaction. It must open the pose panel at
   ~0.55 s with the fixed order: Idle, Walk, Sit, Sleep, Smile, Shy, Joy, Angry,
   Sad, Guitar, Box, Roll, Close, plus Companions.
2. Drag tracks only vertical velocity and falls to a floor. It must track 2D
   velocity, throw with friction, bounce off all four edges and settle.
3. Tap/double-tap have no hearts or sparkles.
4. There is no blink overlay even though the metadata exists.
5. Roaming defaults to bottom-only and the roam box reserves a dock-sized floor.
   It must roam the full usable screen, with the whole sprite kept on screen.
6. Sprite height is `96 × size.scale` on every platform. The verified target is
   96 px on mobile and 120 px on desktop, scaled by the user's size choice.
7. The ticker cap defaults to 24 fps. The verified target is a 30 fps cap
   (performance mode may still lower it).
8. The gallery still shows token prices, lock badges, a balance chip, a DEV
   grant menu and locked/unlocked filters. All 143 companions must be free and
   unlocked, with no token pricing, lock badge or unlock sheet.
9. The overlay has no route to the gallery. The pose panel's **Companions**
   action must open the existing pushed Senpai gallery.
10. The generated catalogue does not carry the blink eye boxes or pose labels,
    so the runtime cannot reproduce Dazai/Gojo labels or Hitori/Dazai blinks.

## 3. Files and routes

### Replace / complete

- `lib/features/companions/companion_overlay.dart` — full-screen roam box,
  2D throw physics, pose panel, hearts/sparkles, blink overlay, 96/120 px sizing,
  30 fps cap, gallery action, lifecycle pause.
- `lib/features/companions/companion_behavior.dart` — deterministic pose state
  machine, manual pose durations, walk/roll requests, drag/fall/land, no random
  long-press pose.
- `lib/features/companions/data/companion_models.dart` — add pose labels and
  blink eye boxes to the generated model.
- `lib/features/companions/data/companion_library.dart` — remove token/unlock
  state; every companion is selectable; default roam anywhere; 30 fps default.
- `lib/features/companions/data/companion_seed.dart` — regenerated with pose
  labels, blink boxes and all-free metadata.
- `lib/features/senpai/senpai_screen.dart` — all-free gallery, active card,
  searchable/scrollable 143-card grid, no token UI, optional close-on-select.
- `lib/features/settings/companion_artwork_screen.dart` — all-free copy, 30 fps
  option, no token balance or pricing.
- `lib/core/navigation/app_navigator.dart` + `lib/app.dart` — shared navigator
  key so the overlay can push the existing Senpai route.
- `tools/generate_companion_assets.py` — emit pose labels/blink boxes, all-free
  seed, and a `--check` mode that verifies exact frame bytes.
- Tests in `test/batch_a2_m6_test.dart`, `test/phase4_m3_test.dart` and any
  gallery assertions.

### Keep

- The pushed hamburger route to `SenpaiScreen`; no new bottom tab.
- `CompanionArtworkScreen` in Settings > Companion and artwork.
- `AppSettingsController` as the persistence boundary.
- The existing 143 asset folders and `pubspec.yaml` declarations.
- Players, readers, launch and profile-picker hide rules.

## 4. Asset and index strategy

- Keep `assets/companions/<id>/frameNN.png` exactly as supplied. Do not rename
  source folders or rewrite PNGs.
- Keep the generated Dart catalogue as the runtime index. No new
  `assets/companions/index.json` is required: the app already resolves frames by
  convention and the seed is the single metadata source.
- Extend the generator to read `frame_anim.eyes` and `pose_labels` from each
  read-only JSON and emit them into `companion_seed.dart`. This adds metadata,
  not image bytes.
- Extend `--check` to compare every referenced runtime frame byte-for-byte with
  the source, verify the 143 pubspec entries, and verify the generated seed.
- Do not bundle unreferenced frames. The current 53.5 MB bundle is unchanged.

## 5. Platform and test plan

- `flutter analyze`.
- `flutter test` (updated companion tests plus the full suite).
- Widget tests for: 143 free companions, Dazai/Gojo labels, pose panel order and
  close/companions actions, tap hearts, double-tap sparkles, blink metadata,
  gallery selection/persistence, overlay hide rules and lifecycle pause.
- Unit tests for: 2D throw friction/bounce/settle, roam bounds, pose durations.
- Android build (`flutter build apk`) and Windows build
  (`flutter build windows`), with artifact paths recorded.
- Runtime evidence on the available Android device: install, launch, open the
  pose panel, switch companion from the gallery, capture screenshots/logs.
- Re-run the Python byte check after the generator changes and record the
  counts/bytes.

## 6. Risks and mitigations

- **Large generated seed:** adding blink metadata only affects two packages
  (12 frames), so the growth is small. Pose labels affect two packages.
- **Overlay navigation context:** `MaterialApp.builder` sits above the Navigator;
  add a shared `GlobalKey<NavigatorState>` rather than guessing with
  `Navigator.of(context)`.
- **Gesture conflict:** tap/double-tap/long-press/drag share one hit area. Keep
  Flutter's gesture arena, use a 500–550 ms long-press, and close the pose panel
  with `TapRegion` so outside taps still reach the app.
- **Full-screen roaming over controls:** the overlay remains touch-transparent
  outside the sprite and pose panel; it never adds a full-screen barrier.
- **Blink coordinates:** eye boxes are in source-canvas pixels. Apply the same
  clip `scale`/`y` and horizontal flip as the sprite; skip packages without
  metadata.
- **Device availability:** if the previously used Android device is not
  connected, still produce the APK/Windows artifacts and record the exact
  runtime evidence limitation instead of claiming a device run.
