# Batch A5 — plan

**Date:** 6 December 2026
**Source:** Batch A5 brief plus the owner's live decisions (conversation).
**Starting commit:** `2d198d8` (A4 close-out); tag `batch-a5-start`.
**Rule:** Batch B is not started. No provider/source install, remote code, scraper or resolver
mechanism is built in this batch.

## Milestones

| Milestone | Scope | Change requests | Exit gate |
|---|---|---|---|
| STEP 0 | Safety snapshot, start tag, WIP capture, token/Premium archive, streaming asset/archive verification, spec record | CR-71, CR-72 | No A5 commit existed; partial CR-72 tree preserved; archives open and hash-match |
| M1 | MOVEXA is fully free: token/Premium UI, settings, strings, tests and assets removed; Tokens tab and badge gone; all companions free; safe local-key migration | CR-71 | `flutter analyze` 0; full tests green; no paid gate/string/route; companion bytes unchanged |
| M2 | Sources shell (S16) in the dock; streaming services restored from the archived tree, Movies & Series only; sample catalogues SAMPLE-labelled in debug; logo index/provenance | CR-72 | `flutter analyze` 0; full tests green; dock/order/routes/empty state covered; streaming row position and See All copy verified |
| STEP 3 | Profile + split-per-ABI release APKs, scans, device pass using the `DEVICE_TEST_41` adb whitelist | CR-71, CR-72 | APK hashes/sizes recorded; device checks PASS or named PARTIAL; no crash/ANR |
| STEP 4 | TRACE, REPORT, HANDOFF, state/decision updates, final scans | Both | Docs committed; Batch B untouched |

## M1 checklist

- [x] Remove the Tokens dock tab, balance badge and `TokenService` mock ledger.
- [x] Remove `tokens_premium_screen.dart`, S74 route and Profile “Premium subscription” /
      “Tokens & Premium” entries.
- [x] Remove token/Premium rows from Settings, Appearance/Preferences, Onboarding, Pair TV,
      downloads, detail, Senpai and companion screens.
- [x] Unlock all 143 companions; Osage-chan remains default; companion packages untouched.
- [x] Drop old local token keys through a safe migration; backup/restore stays compatible.
- [x] Remove Premium/lock labels and icons; keep official provider names such as
      “Paramount+ Premium” (not a MOVEXA entitlement).
- [x] Archive tag/branch, zip and restore steps (`archive-tokens-premium-2026-12-06`).

## M2 checklist

- [x] Restore S16 Sources with header, filter/search actions, Streaming/Manga/Novel tabs,
      “Search sources”, PINNED header and the empty state.
- [x] Dock = Home, My List, Sources, Profile plus the separate round section switcher.
- [x] Leave repository/provider/extension installation, network install, local video picker and
      playback out of A5.
- [x] Restore streaming source, routes, Home row, See All, provider pages, Customise Home entry,
      settings and tests from `archive-streaming-services-2026-12-04`.
- [x] Keep the Home row at the same position above Continue and outside the nine content rails.
- [x] Keep streaming scoped to Movies & Series; See All copy is “Browsing only. Titles still play
      through your own source”.
- [x] Show a debug-only SAMPLE label on provider catalogues; release stays clean.
- [x] Index the 95 bundled streaming files as user-provided with archive provenance.
- [x] Keep neutral initial tiles where no logo file exists.

## Verification plan

1. `dart format` on touched Dart files.
2. `flutter analyze` — target 0 issues.
3. `flutter test` — full suite green.
4. Static scans: no token/Premium route, string, paid gate, ad/payment SDK, secret, keystore,
   remote-code or source-install mechanism.
5. Companion package check: 143 packages, 2,422 frames, 53,547,587 B byte-identical.
6. Build profile APK and split-per-ABI release APKs; record size/SHA-256.
7. Device pass over the `DEVICE_TEST_41.MD` adb whitelist, adapted to A5: dock order, Sources
   empty state/tabs/search, streaming row/See All/provider page, SAMPLE badge absent in release,
   no crash/ANR, reduce-motion and Performance mode respected.
8. Do not commit captures; write `docs\BATCH_A5_DEVICE_CHECKS.md`, `BATCH_A5_TRACE.md`,
   `BATCH_A5_REPORT.md` and `SESSION_HANDOFF.md`.

## Stop point

Stop after A5 close-out. Do not start Batch B, do not add install flows, and do not re-enable
AniList or change the network allowlist.
