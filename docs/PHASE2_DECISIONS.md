# MOVEXA Phase 2 decisions

**Status:** recorded before implementation.
**Date:** 27 November 2026.
**Scope:** decisions taken while building Phase 2 (design system V2 and shell) that were not already
locked by the user. Each row is changeable; the “change later” column says where.

The nine token questions Q-92–Q-100 were answered by the user and are locked in
`SPEC_V2/00_DECISIONS_LOCKED.md` (D-TOK-22–D-TOK-30). They are not repeated here.

| ID | Decision | Why | How to change later |
|---|---|---|---|
| P2-D01 | Phase 2 is the plan’s design-system/shell rework, not a new content phase. Home keeps local mock data. | `07_PHASE_PLAN_V2.md` §3. | Change the phase plan. |
| P2-D02 | Top bar uses a solid `surface` fill, no blur; action order is Search, Notifications, Chat. | Q-02 recommendation A; blur radius is `[UNKNOWN] U21`. | Swap the top-bar widget in `home_screen.dart`. |
| P2-D03 | Drawer enters from the left with a 320 ms `easeOutCubic` transition. Width is **356.6 dp**, derived from the kit settings card because the kit has no drawer width. | Q-03 recommendation A; nearest kit component. | `AppSizes.drawerWidth` and the drawer animation in `root_shell.dart`. |
| P2-D04 | The drawer opens from the symbol logo and a left-edge swipe. No sixth dock tab and no separate floating button. | S04 bans a sixth tab; the kit has no drawer-button geometry, so a button would invent a number. | Add an entry point if a kit frame is supplied. |
| P2-D05 | Splash uses a clearly marked placeholder lockup: an “M” symbol tile, the MOVEXA wordmark and the approved tagline. Final brand art is not invented. | Q-04 is still open; the phase allows a marked placeholder. | Replace the placeholder widget with the final asset. |
| P2-D06 | Ship the eight kit accents only; bundled fonts only; no custom hex and no font download. | Q-05 recommendation A. | Add custom accents/fonts only after a new token decision. |
| P2-D07 | Companion is ON by default as a stored setting, but no companion character is drawn on Home until Q-06 supplies a size/anchor. S85 shows a labelled placeholder preview. | `04_DESIGN_SYSTEM_V2.md` §8.7 says “do not ship a guessed size”. | Add the character when Q-06 has numbers. |
| P2-D08 | Settings keep the kit group order and show unconfigured service rows as inert “Not configured” gates. | Q-09 recommends hiding them, but the Phase 2 hard rule says service features stay “Not configured” gates. | Hide rows once services are configured, or add a visibility rule. |
| P2-D09 | The dock has five protected tabs; hide/reorder is removed from S43. S43 shows fixed rows and a live preview. | Q-90/Q-88 recommendation A; C-01. | Re-enable only by a new decision. |
| P2-D10 | Player controls: play/pause, seek and back are always present; subtitles and audio are optional; quality lives in overflow; Cast is absent. Reorder handles are deferred until a real player control set exists, so the fixed rows are shown locked. | Q-18 recommendation B and S46; the player is not built in Phase 2. | Change the fixed set in `app_settings.dart` and S46. |
| P2-D11 | Tap zones offer previous page, next page and toggle controls; “none” is removed. | Q-19 recommendation A, adapted to the reader actions the app actually has. | Add player actions when the player exists. |
| P2-D12 | One generic error sentence; an internal reference may appear only when it contains no personal data. | Q-40 recommendation A. | Change copy in S03/S65. |
| P2-D13 | Loading uses the kit 5 s source probe; no 10 s fallback timer is invented. | Q-91 recommendation A. | Add a token only after approval. |
| P2-D14 | Accessibility baseline: semantic labels, platform text scaling, contrast, reduced motion. | Q-89 recommendation A. | Expand to a WCAG audit later. |
| P2-D15 | U21 candidates: divider 12 %, scrim 54 %, search fill `surface2`, solid dock, Material/Cupertino icons, dialog radius 14 dp (nearest kit card; the old 20 dp was invented). | U21 recommendation A; the kit has no dialog radius. | Change the token values in `app_theme.dart`. |
| P2-D16 | S42 stores an app-face preview only; native icon switching is not wired. | U31 is a native-channel task and the Phase 2 rule allows a placeholder. | Wire the icon channel in a later phase. |
| P2-D17 | No token balance, Premium state, S74 or Settings token row is built in Phase 2. The profile cap stays at 1. | The phase plan puts token UI in Phase 6 and real tokens in Phase 7; hard rule 1 says do not build them early. | Add the DEV-ONLY mock in Phase 6. |
| P2-D18 | The Profile dock tab opens the S37 local-profile shell. One local profile “You” exists; Kids Mode, PIN and Add profile are “Coming soon” gates. | S38/S39 and account logic are Phase 6. | Replace the shell in Phase 6. |
| P2-D19 | The drawer lists six sections. Anime, Movies & Series, Manga and Novels switch the local Home mode; Songs and Visuals show “Coming in a later phase”. | Phase 4 builds Songs/Visuals; no fake catalogue is allowed. | Point them at S66/S69 in Phase 4. |
| P2-D20 | Home default order is fixed hero, fixed Watch List, Continue Watching, Trending Now, Popular This Week, Recently Released, Top Rated. | Q-10 recommendation A plus Q5-015. | Change the default list in `app_settings.dart` and S44. |
| P2-D21 | Watch List uses local mock progress; See All opens the S08 stub. | Q5-015; S08 is Phase 3. | Wire real history in Phase 3. |
| P2-D22 | S01 routes to S37 when no local profile is selected, otherwise S04; 1600 ms hold, 1100 ms loader; static under reduced motion. | S01 spec and kit timing. | Change the boot gate in `splash_screen.dart`. |
| P2-D23 | S03 is reachable from a boot-gate failure, never loops automatically and shows no stack trace. | S03 spec and Q-40. | Add diagnostics only if approved. |
| P2-D24 | S49 keeps `Download/MOVEXA` as the default path and shows profile ownership; no filesystem permission, move or free-space query is performed. | S49 spec; downloads are Phase 9. | Wire the path picker and storage query in Phase 9. |
| P2-D25 | S87 has nine local categories; Account & Security is locked ON; the permission banner is a “Not configured” gate; quiet hours are absent. | S87 spec, Q-46 and U30. | Wire local notifications and permission later. |
| P2-D26 | S86 uses the platform text scale; there is no in-app scale slider. Reduced motion is shared with S41. | S86 spec says “uses platform scaling”. | Add an override only if approved. |
| P2-D27 | Per-section Reset exists on S41, S42, S44, S46, S47, S48, S49, S85, S86 and S87. S43 has no owned state, so it has no Reset. The Settings root has no global reset. | Q5-087 scoped reset; P2-D09 makes the dock fixed. | Add a group-level reset if approved. |
| P2-D28 | All colours, type sizes, spacing, radii, component sizes and motion values live in `app_theme.dart`; widgets use tokens. Missing values copy the nearest kit component and are logged. | User rule 2 and the Phase 2 acceptance check. | Change the token file only. |
| P2-D29 | Chat opens the S72 stub; shared watchlists, account deletion and account export remain absent. | Hard rule 3. | Enable in the phase that owns them. |
| P2-D30 | No network, Firebase, login, backend, secret, keystore or `key.properties` is added. Service features remain gates. | Hard rules 1 and 5. | Phase 7. |
