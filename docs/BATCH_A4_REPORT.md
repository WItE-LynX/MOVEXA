# Batch A4 — report

**Date:** 5 December 2026
**Task:** `D:\MOVEXA\prompts\BATCH_A4 .md\TASK_ MOVEXA BATCH A4_ apply my change l.txt`
**Baseline:** `a464c53` (tag `batch-a4-start`)
**Final code head:** `2f742d1` (`batch A4: M7 aesthetic and performance`);
trace/report/handoff and this close-out commit follow it.
**Device:** Samsung SM-A217F `RZ8N824RNGF` — **not attached during STEP 3**, so
device-only checks are BLOCKED; see `docs\BATCH_A4_DEVICE_CHECKS.md`.

## Summary

Batch A4 applied CR-54 through CR-63 on top of A3:

- **CR-54 Companions V2:** Osage-chan is the one free companion; Hitori is
  locked at 90 tokens. State changes are eased/bridged, idle behaviour is
  weighted, effects are pooled at 64 particles, and the pre-M5 touch map and
  every companion setting were restored per the owner's override.
- **CR-55:** root-caused the dock-collapse regression (the root shell never
  passed the callback to non-Home tabs) and shared one persisted controller
  across Home, My List, Tokens, title and Settings. Appearance > Collapse dock
  while scrolling, default On.
- **CR-56:** archived streaming services (tag/branch/zip), then removed the
  Home row, See All, provider screens, facets, routes, strings, bundled
  streaming logos and their asset rows. `user_assets\streaming_logos` is
  untouched.
- **CR-57/58:** nine data-driven rails per content type with the exact labels,
  chips, per-rail remembered choice, working filters and Customise Home.
- **CR-59:** two-pane See All with animated options, lazy grid, Filters badge,
  and a simple grid for no-chip rails; verified in widget tests at 360/411 dp
  and 1080 × 2256.
- **CR-60:** one ten-section universal filter sheet with live count, removable
  chips, reset and hidden empty facets.
- **CR-61:** token economy v2 (daily 3, day-7 +7, ad 1 × 5/day with cooldown,
  invites, 169/549 redeems, history). Watch-time earning is gone. Debug/profile
  mocks; release shows “coming with accounts”.
- **CR-62:** per-profile local Like heart plus master/three notification
  toggles wired into S14; release invents no count and shows an empty inbox.
- **CR-63:** shared fade-through route transition, display-size image decodes,
  400-entry image cache, 700/600 px build-ahead, 24-image rail prefetch,
  hero-clock pause off screen, animated Tokens tab, new APK/payload numbers.

**Owner override (A4-D28):** AniList is switched off at runtime. `main.dart`
leaves `MetadataService` unconfigured, so Home/Search/Genres/details use the
local placeholder catalogue. Home renders the exact CR-57/CR-58 nine rails
instead of live AniList aliases; the order and labels are tested for all four
types. AniList code/queries/allowlist stay in the tree for a later opt-in.

## Counts

| Status | Count |
|---|---:|
| DONE | 18 |
| PARTIAL | 2 |
| UNVERIFIED-ON-DEVICE | 0 |
| NEEDS-FILE | 0 |
| BLOCKED (device-only row) | 1 |

The two PARTIAL rows are CR-63c (See All/title/forward route settle not
re-measured on the final build; cold Home first pass 17.4 %) and the A3
performance leftover. The STEP 3 device pass as a whole is BLOCKED.

## Performance — before and after

Profile mode, `MOVEXA_FRAMES`, 60 Hz (16.67 ms budget). “Before” is the A3
close-out; “after” uses the AniList-off local profile build, which is the
closest measured build to the final UI (the final build adds the cache cap 400).

| Scenario | Before (A3) | After (A4 local profile) | Result |
|---|---|---|---|
| Home scroll, steady | median 3.3 % / p90 14.16 ms; worst window 25.7 % | **2.0 % / p90 14.84 ms** | Passes; steady window below 15 % |
| Home first scroll | 25.7 % worst | 17.4 % / p90 19.95 ms | Still above 15 % on the cold pass |
| Home rapid reversal | 25.3 % / p90 21.41 ms | **5.3 % / p90 15.42 ms** | Passes |
| My List | 3.6 % / p90 13.93 ms | **3.3–5.6 % / p90 15.67–16.18 ms** | Passes |
| Home route settle | 11.5 % / p90 17.83 ms | not re-measured | No claim |
| See All / title page | A3 title 5.2 % / p90 14.43 ms | not re-measured | No claim |

The earlier live-AniList M7 build measured 3.3 % / p90 14.88–15.03 ms steady but
41.6 % / 27.59 ms on the cold first scroll; remote decoding was the cost. That
path is now disconnected. PSS was not captured on the final build because the
device is absent; A3 release PSS was 173,615 KB Home / 177,780 KB profile.

## Builds

| Build | Bytes | SHA-256 |
|---|---:|---|
| Profile (`app-profile.apk`) | **151,234,652** | `630FC10B369D0E8E4994C1248FC78ED3B75DF392680B2BFE76B102F45A7F9666` |
| Release arm64 (`app-arm64-v8a-release.apk`) | **92,673,629** | `1B57C91961429FE79D35B9E7723250156322C8CE4679FFB0F9E2E9450E16B17B` |
| Release armeabi-v7a | 90,250,097 | built, not installed |
| Release x86_64 | 94,196,985 | built, not installed |

**Streaming-removal delta:** A3 release 94,451,990 B → A4 release 92,673,629 B
= **−1,778,361 B (−1.9 %)**. A3 profile 175,687,258 B → 151,234,652 B =
**−24,452,606 B (−13.9 %)**. A3 debug arm64 231,879,963 B → M6 debug arm64
209,397,847 B = **−22,482,116 B (−9.7 %)**. The current debug APK is a default
all-ABI build (248,238,904 B) and is not comparable.

**Companion payload:** **143 companions, 2,422 frames, 53,547,587 B**,
rechecked byte-identical; that is 57.8 % of the release APK. Reduction proposal
(not applied): keep key poses only and re-encode the rest as WebP/deduplicated
frames; this needs an art-quality decision.

## Verification

- `flutter analyze`: **0 issues**.
- `flutter test`: **407 passed** (full suite, `build_logs/a4_m7_full_tests3.txt`).
- Settings registry: **54 WIRED, 0 WIRED-LATER, 29 REMOVED**;
  `test/settings_registry_test.dart` passes; `docs\SETTINGS_AUDIT.md` refreshed.
- Companion generator `--check`: 143 / 2,422 / 53,547,587 B / 0 mismatches.
- Archive: tag and branch `archive-streaming-services-2026-12-04`; zip
  1,273,374 B, SHA-256
  `1BC5E1E1C7B99ED06631C226B7DC2DD42E5ED73E6D6401D2E935258A0868EA9A`,
  116 entries, opens.
- Scans: no keystore/`key.properties`, no Firebase, no ad SDK, no secrets, no
  URL host outside the allowlist, no streaming code/assets in `lib`, no new raw
  colour or font size on A4 surfaces, no deferred feature made visible.
- **BLOCKED:** installing either APK, every device capture, PSS, release
  scenario replay and phone-capture cleanup. `adb devices` is empty.

## Deviations and open edges

1. Live AniList is off; Home, Search, Genres and detail metadata use the local
   placeholder catalogue. Settings copy still names AniList as the metadata
   source and the Online metadata toggle has no visible network effect.
2. No Android device was attached at STEP 3. No device result is claimed.
3. CR-63c remains PARTIAL: the cold Home first scroll is 17.4 %, and See All,
   title and forward route settle were not re-measured on the final build.
4. Five screens have no verified visual reference: **S74 (Tokens), S85
   (Companion settings), S87 (Notifications), S88 (About/privacy metadata) and
   S91 (archived streaming)**. They were built from the spec, kit and existing
   design system; their look is not verified.
5. The A4-D21 owner override keeps the pre-M5 companion touch map (hold to open
   the menu, tap to pet, double-tap to cheer) instead of CR-54c's single tap.
6. AniList/MAL/Simkl metadata-tracker logos remain under `assets\providers`;
   they are unused and are not streaming-service assets.

## What the owner must provide or decide

**Batch B / services**

- Accounts and backend (identity, sync, server-authoritative token ledger,
  notification delivery, like/comment counts).
- Ad provider and consent flow; Kids Mode must stay ad-free.
- Real “Now Playing” usage data; the current order is a labelled sample.
- A metadata provider for Movies & Series (and whether AniList returns at all).
- AniList API terms/attribution before distribution or monetisation.
- YouTube embed notice/privacy wording.
- Companion art rights and the package choices for any ambiguous names.

**ASK list**

1. Confirm Osage-chan (`16xux7jd`) as the one free companion and Hitori
   (`hitori`) at 90 tokens; list any alternative packages you prefer.
2. Confirm daily reward 3 / day-7 bonus 7, ad 1 × 5/day, invite limits
   (10/month, 30 days total) and redeem prices 169/549.
3. Confirm the Length thresholds: Short ≤12 episodes / ≤60 min / ≤30 chapters;
   Long >26 / >150 min / >100 chapters; Medium between.
4. Decide the “Official links” treatment on details now that streaming is gone.
5. Decide whether to remove the dormant AniList code, allowlist, copy and the
   `assets\providers` logos, or keep them for a later opt-in.
6. Provide visual references for S74, S85, S87 and S88 if the current look is
   not acceptable.

## Device follow-up (when the phone is reconnected)

1. `adb devices` → authorise `RZ8N824RNGF`.
2. Install the profile APK; confirm Home nine-rail order/labels for all four
   types, chip changes, See All at three widths, filter sheet, companion menu,
   Tokens/likes/notifications, Kids Mode, dock on every tab.
3. Record Home, My List, route settle, See All, title, Senpai and Tokens with
   `MOVEXA_FRAMES`; capture PSS.
4. Install the arm64 release APK; repeat the three heaviest scenarios and check
   the release “coming with accounts” states.
5. Pull and delete `/sdcard/MOVEXA_TEST/*`; do not commit captures.

**STOP — Batch B not started.**
