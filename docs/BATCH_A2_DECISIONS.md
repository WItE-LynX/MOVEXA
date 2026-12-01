# Batch A2 — decisions and judgement calls

Task: `D:\MOVEXA\prompts\BATCH_A2.md\TASK_ MOVEXA BATCH A2_ apply my change l.txt`
Started: 1 December 2026. Each entry records what was ambiguous, what was measured, and what was chosen. Questions that need the user are repeated in the final ASK list.

## D-TOK-68 — hero height interpretation (CR-35)

**Measured before change**

- Widget/layout test surface: 360 × 800 dp; hero and the Schedule/Genres tiles share the same line at 400 dp, i.e. **0.500** of the layout height. The old assertion in `phase41_m3_test.dart` was exactly 0.50.
- Device capture 720 × 1600 px (`visual_ref/verify/ui_home_ms2.xml`): hero ends and the Schedule tile begins at y = 787 px. The app's usable height in that dump is 1574 px (1600 px screen minus the 26 px navigation-bar area used by the Flutter view), so the line is **787 / 1574 = 0.500**. Relative to the full screenshot it reads 0.492.

**Conflict**

CR-35 says to make the hero taller, extend it down to where the tiles start today, and move the tiles down by however much the hero grows. In the shipped layout the hero already ends exactly where the tiles start, so "down to that line" produces zero growth and zero tile movement. The only reading that satisfies "make the hero taller" and "move the tiles down" is to treat the measured 0.50 line as the minimum and choose a visibly taller hero above it.

**Chosen interpretation**

- Hero fraction: **0.58** of the layout height (was 0.50). This is a deliberate, visible increase of 0.08, not an accidental side effect.
- Tiles now begin at the new hero bottom: 913 px in the 720 × 1600 device capture = 913 / 1574 = 0.58 (0.571 of the full screenshot). Delta from the measured old line: +126 px, +0.08.
- Layout tests assert `AppSizes.heroHeightFraction` (0.58 ± 0.01) at 1080 × 2256 and 720 × 1600 and assert the first quick tile top equals the hero bottom.
- Full-bleed top, both fades, the logo/text lock-up, the top buttons, the page dots and the 8–15 % artwork zoom (12 %) are unchanged. Parallax remains 24 dp and is skipped in reduce-motion.
- If the user intended "keep 0.50, only remove a perceived gap", the single-line revert is `AppSizes.heroHeightFraction = 0.5` plus the two test values. Logged for the ASK list.

## D-TOK-69 — catalogue expansion and truth rules (CR-38)

- The local catalogue is now **46 titles per content type** (6 handcrafted seeds + 40 deterministic originals), well above the 40 minimum. All titles are fictional; no third-party title, poster, logo or metadata was added.
- Anime kinds: Anime (Japan), Donghua (China), Korean animation (South Korea), Western animation (USA/UK/France/Canada/Germany). Origins are enforced by test, not by convention.
- Manga kinds: Manga (Japan), Manhwa (South Korea), Manhua (China), Comics (USA/UK/France), Webcomic (creator origin: USA/UK/Canada/Brazil), Webtoon (South Korea).
- Novel kinds: Light novel (Japan), Web novel (creator origin), Chinese web novel (China), Korean novel (South Korea), Western fiction (USA/UK/Canada/France/Germany).
- Movies & Series carry format (Movie/Series/other), origin and real audio/subtitle arrays. Every derived filter value has at least one result because filters are built from the visible entries.
- Manga and Novels keep translation data for detail pages but never expose a language badge, `[Language]` suffix, DUB/SUB marker or language facet. Ratings remain top-left on every poster; language stays top-right.
- Old fixtures that asserted reading-language badges/suffixes were updated to the new CR-38 rule; the data they test was not deleted.

## D-TOK-70 — Sources wording outside the dock (CR-36)

The S16 route, enum value, root-tab entry and stub screen are gone. The settings section formerly called "Sources & trackers" is now "Services & trackers"; the dead "Providers hub", "Source priority" and "Source health" rows were removed rather than left as links to gated stubs. Tracker, streaming-service, Discord and TV-pairing rows remain because they are clearly gated services, not a source-catalogue mechanism. S15/S27/S28 route stubs still exist for the settings audit (M7) but are no longer reachable from Settings.

## D-TOK-71 — Tokens dock icon

The dock uses `Icons.workspace_premium_rounded` (crown/medal) for the Tokens tab, not the two-circle `toll` glyph, so the tab reads as the requested token/crown destination. The S74 screen itself keeps its existing card language and glass; the dock badge shows the same local mock balance as the screen (42 in the signed-in scenario, hidden at zero).

## D-TOK-72 — Performance mode semantics changed for CR-45

On no longer only halves blur; it removes the dock/menu/sheet `BackdropFilter` entirely and keeps the tinted glass, border and gradient, so the glass look remains without the full-surface GPU pass. Auto is now a real governor: two consecutive short (90-frame) recorder windows over the CR-45 thresholds switch it to the reduced mode, six calm windows restore it, and `ActivityManager.isLowRamDevice()` starts it reduced on low-RAM phones. A manual On/Off is never overridden. The old CR-22 assertion (`glassBlurScale == 0.5` On) was updated to `0`; the Phase 4.1 report's claim that Off removes blur was inverted, and this fixes the intent. Cold-start warm-up (first Home window ~17.6 %) is documented as remaining, not hidden.

