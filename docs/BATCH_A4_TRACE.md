# Batch A4 — requirement trace

**Task:** `D:\MOVEXA\prompts\BATCH_A4 .md\TASK_ MOVEXA BATCH A4_ apply my change l.txt`
**Date:** 5 December 2026
**Starting commit:** `a464c53` (tag `batch-a4-start`)
**Step commits:** `98aab6a` specs · `6170a75` plan/decisions · `42b0301` archive ·
`8037926` M1 · `39baa4c` M2 · `ba98628` M3 · `be1dc40` M4 · `daa5d68` M5 ·
`54aca78` M6 · `23bfb6e` spec corrections · `2f742d1` M7.

Status vocabulary:

- **DONE** — code + automated test + the best available evidence; any remaining
  device-only edge is named in the row.
- **PARTIAL** — shipped with a named open edge.
- **UNVERIFIED-ON-DEVICE** — code/test only, final build not observed.
- **NEEDS-FILE** — waits for a file or reference from the owner.
- **BLOCKED** — cannot be completed in this environment.

> **Device pass:** the phone was absent during STEP 3 but connected on 5 Dec at
> 20:39. The profile build was exercised and the arm64 release build installed
> at 21:30; the partial results are in `docs\BATCH_A4_DEVICE_CHECKS.md`. Rows
> still waiting on a device are marked PARTIAL, not BLOCKED.

## CR-54 — Companions V2

| ID | Requirement in one line | Status | Evidence | Notes |
|---|---|---|---|---|
| CR-54a | Osage-chan is the one free companion; Hitori is locked at 90 tokens; both found by package name | DONE | `CompanionLibrary.freeCompanion`, gallery order; `batch_a4_m5_test.dart`; M6 device `a4_m6_start2.png`; asset check 143/2,422/53,547,587 B | A4-D01/D17. Osage package `16xux7jd`; Hitori `hitori` now 90 tokens. |
| CR-54b | Eased state changes, anticipation, squash/stretch, overshoot, blink, weighted idle variety, natural facing, no pops | DONE | `CompanionBehavior`/`CompanionOverlay`; `batch_a4_m5_test.dart` (14 pass); A4-D18/D19 | Transform bridging for transitions without frames; 30 fps cap, 12 fps under Performance mode. |
| CR-54c | Hold opens the menu; one option tap closes it; defined holds; drag/double-tap interrupts; held-pose tap reacts | DONE | `batch_a4_m5_test.dart`; A4-D09/D21 | Owner override restored the pre-M5 touch map (550 ms hold, tap pets, double tap cheers). |
| CR-54d | Cute original vector effects, one painter, capped pool, reduce-motion/Performance switch | DONE | `companion_effects.dart`; pool/particle tests; A4-D20 | Eight effects, 64-particle cap, Settings > Companions > Special effects default On. |
| CR-54e | Device frame sequences and touch check | PARTIAL | M5 device captures (`a4_m5_menu.png`, `a4_m5_sit.png`, `a4_m5_effects.png`); final build not re-run | Automated behaviour is covered; no frame-sequence recording. |

## CR-55 to CR-62

| ID | Requirement in one line | Status | Evidence | Notes |
|---|---|---|---|---|
| CR-55 | Root-cause and fix the dock collapse on every scrolling tab; fixed round button; persisted Appearance toggle | DONE | `DockVisibilityController`; `batch_a4_m1_test.dart`; M1 commit `8037926`; final Home `a4_final_home4.png`; My List `a4_check_mylist.png` | Root cause: only Home received a collapse callback; `RootShell` never passed it to other tabs. Setting `app.dockCollapse` default On. Every-tab scroll not re-recorded on the final build. |
| CR-56 | Archive then remove streaming services, logos, routes, facets, strings; keep user assets and backups | DONE | Tag/branch `archive-streaming-services-2026-12-04`; zip 1,273,374 B SHA-256 `1BC5E1E1…68EA9A`; `docs\ARCHIVED_FEATURES.md`; source/asset scans; M1 commit | Debug arm64 APK fell from 231,879,963 to 209,397,847 B (−22,482,116 B, −9.7 %). No streaming surface in the final-build captures. |
| CR-57 | Movies & Series exact nine rails, labels, chips, working chip filter, Customise Home | DONE | `rail_catalogue.dart`; `batch_a4_m3_test.dart`; `batch_a4_m7_test.dart` local-feed order/labels; `batch_a4_m4_test.dart` | Local placeholder feed uses the exact catalogue; no live AniList override (A4-D28). |
| CR-58 | Anime/Manga/Novel exact nine rails and chips, working filters, Kids Mode | DONE | `rail_catalogue.dart`; `batch_a4_m3_test.dart`; Kids Mode tests; local-feed order test | Live AniList mapping exists but is disconnected by owner request; the local catalogue supplies the rails. |
| CR-59 | Two-pane See All, left options, right lazy grid, Filters badge, simple grid for no-chip rails, 360/411/1080 widths | DONE | `see_all_screen.dart`; `batch_a4_m3_test.dart` three-width/overflow tests; final 411 dp `a4_seeall_pane.png`; no-chip `a4_seeall_final.png` | 360/1080 captures are from the M3 build, not the final build. |
| CR-60 | Ten-section universal filter sheet, live count, removable chips, Reset, no contradictions, facets hidden when unsupported | DONE | `filter_sheet_v3.dart`; `batch_a4_m4_test.dart`; final device sheet `a4_filters_final.png` (live count 103→24) | AniList-origin chips are hidden/backed only by local data while the provider is off. Season is omitted when the source has no season data. |
| CR-61 | Tokens v2 UI/economy: daily 3 + day-7 bonus, ad 1×5/day cooldown, invites, 169/549 redeems, history, release coming-with-accounts | DONE | `TokenService`; `tokens_premium_screen.dart`; `batch_a4_m6_test.dart`; device `a4_m6_daily_claimed/_ad_claimed/_invite_full/_premium/_history.png` | Watch-time earning removed. Kids Mode has no ads/invites. Release cards cannot claim. Spec `23bfb6e`. |
| CR-62 | Local per-profile Like heart/haptic, demo counts debug/profile only, notification master + three sub-toggles filtered into S14 | DONE | `LocalLikeService`; S87/S14 code; `batch_a4_m6_test.dart`; device `a4_m6_like.png`, `a4_m6_notif_*.png`, `a4_m6_inbox_*.png` | Release has no invented count; inbox is empty until Batch B. A4-D07/D22–D25. |

## CR-63 — aesthetic, performance and APK

| ID | Requirement in one line | Status | Evidence | Notes |
|---|---|---|---|---|
| CR-63a | Modern/dreamy shared surfaces, glass, gradients, calm spacing, delicate motion, animated transitions, reduce-motion aware | DONE | Shared `AppPageTransitionsBuilder`; theme; `batch_a4_m7_test.dart`; existing design blocks | Visual judgment is MANUAL; no new raw colour/size literal added. |
| CR-63b | New rails, chips, See All and Tokens follow the same system | DONE | Same theme/cards/typography; animated Tokens tab switch; widget tests | Final look not device-judged. |
| CR-63c | Home/My List/route settle/See All/title ≤15 % jank and p90 ≤25 ms profile; display-size prefetch, bounded cache, lazy builders, 70 % prefetch | PARTIAL | Local profile: Home steady 2.0 %/p90 14.84 ms, first pass 17.4 %/19.95 ms, reversal 5.3 %/15.42 ms; My List 3.3–5.6 %/15.67–16.18 ms. Device: best Home 3.6 %/15.12 ms, first pass 29.0 %/29.93 ms; PSS 161,967 KB | See All, title and forward route settle were not re-measured. The cold first pass misses the target; only one device Home window met it. |
| CR-63d | Re-check APK size and 53.5 MB companion payload; propose reductions only | DONE | Profile 151,234,652 B SHA-256 `630FC10B…7F9666`; arm64 release 92,673,629 B SHA-256 `1B57C919…B17B`; payload 53,547,587 B; generator `--check` 0 mismatches | Reduction proposal in the report; nothing applied. |

## Leftovers from the previous batch

| Item | Status | Evidence |
|---|---|---|
| A3 Home performance misses (25.7 % / 25.3 % reversal) | PARTIAL | Steady Home is 2.0 %, reversal 5.3 % in the local profile build; first cold pass 17.4 %. Device best 3.6 %/15.12 ms, first pass 29.0 %/29.93 ms; PSS 161,967 KB. |
| A3 live AniList dependency | DONE (superseded) | Owner asked to stop AniList; `main.dart` leaves `MetadataService` unconfigured, local exact rails (A4-D28). |
| `MY_FIXES.md` | DONE (none) | File absent; nothing to import. |
| Companion byte-identity | DONE | `143 companions, 2422 frames, 53,547,587 bytes, 0 missing/mismatched/extra`. |

## Counts

| Status | Count |
|---|---:|
| DONE | 18 |
| PARTIAL | 3 |
| UNVERIFIED-ON-DEVICE | 0 |
| NEEDS-FILE | 0 |
| BLOCKED | 0 |
| **Total checked rows** | **21** |

The three PARTIAL rows are CR-54e, CR-63c and the A3 performance leftover. The
final-build device pass is partial; see `docs\BATCH_A4_DEVICE_CHECKS.md`.
