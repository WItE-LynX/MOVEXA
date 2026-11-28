# MOVEXA Phase 2.2 number audit

**Status:** complete.
**Date:** 28 November 2026.
**Scope:** every numeric token changed during the Phase 2.2 visual shell and the Step 1 carry-over
into Phase 3.
**Rule:** kit values win numbers (`VISUAL_REFERENCE_RULES.md` R2). A number measured from a frame is
`[OBSERVED]` and only locates the matching kit token; it never becomes a production constant.

## 1. Tags

| Tag | Meaning |
|---|---|
| `[KIT]` | Rebuild-kit token from `04_DESIGN_SYSTEM_V2.md`. |
| `[Z-EST]` | Estimate from the old-app screenshots. Not a production source. |
| `[DERIVED]` | Derived from the nearest kit component or by a stated percentage. |
| `[OBSERVED]` | Measured on a 1080-wide frame only to find the kit token. |

## 2. Reverted tokens

The Phase 2.2 shell used measured/estimated numbers in several places. They were replaced with the
kit values below. `Old` is the Phase 2.2 value; `New` is the value now in `app_theme.dart`.

| Token | Old | New | Source | Note |
|---|---:|---:|---|---|
| `AppSpacing.pageInset` | 24 | **28** | `[KIT]` 06 §8 | 28 dp phone page inset. |
| `AppSpacing.dockHeight` | 62 | **54.9** | `[KIT]` 06 §5.2 | Dock height. |
| `AppSizes.dockWidth` | 261 | **367** | `[KIT]` 06 §5.2 | Preview width; the live dock uses `Expanded`. |
| `AppSizes.dockHeight` | 62 | **54.9** | `[KIT]` 06 §5.2 | Same token as spacing. |
| `AppSizes.dockItemWidth` | 65 | **72.4** | `[KIT]` 06 §5.2 | Item pitch. |
| `AppSizes.dockActiveHeight` | 48 | **38** | `[KIT]` 06 §5.2 | Active pill. |
| `AppSizes.dockBottomMargin` | — | **51.8** | `[KIT]` 06 §5.2 | New token; used as the floating-dock bottom margin. |
| `AppSizes.dockLabel` | 11 | **10** | `[KIT]` 06 §4.1 | Dock label size. |
| `AppSizes.dockSideInset` | 23 | **28** | `[KIT]` 06 §8 | Same phone page inset. |
| `AppSizes.posterWidth` | 100 | **106.7** | `[KIT]` 06 §5.5 | Home grid card. |
| `AppSizes.posterHeight` | 150 | **163.8** | `[KIT]` 06 §5.5 | Home grid card. |
| `AppSizes.posterGap` | 14 | **14.5** | `[KIT]` 06 §5.5 | Home grid gap. |
| `AppSizes.posterRadius` | 10 | **12.2** | `[KIT]` 06 §5.5 | Home poster radius. |
| `AppSizes.posterRailInset` | 21 | **removed** | `[KIT]` 06 §8 | The rail now uses the 28 dp page inset. |
| `AppText.railTitle` | 16 / 700 | **22 / 600** | `[KIT]` 06 §4.1 `text.title` | Rail header. |
| `AppText.seeAll` | 12 / 500 | **13 / 500** | `[KIT]` 06 §4.1 | Caption/label size. |
| `AppText.continueTitle` | 16 / 600 | **17 / 600** | `[KIT]` 06 §4.1 `text.headline` | Continue-card title. |

## 3. S37 Who’s watching

There is **no S37 screenshot**. The kit values come from `S37_Profile_picker.md` §7 and the design
system. The user asked for a larger avatar, spacing, title and pill; that is an R8 override and is
recorded in `docs/TUNE_LOG.md`.

| Token | Old | New | Source | Status |
|---|---:|---:|---|---|
| `profileAvatarLarge` | 88 | **96** | `[Z-EST]` + R8 override | **Deviation.** Kit avatar diameter is 72 (radius 36). |
| `profileTileGap` | 18 | **8–32 adaptive** | `[KIT]` 32 max (`space.7`) | **Deviation.** Kit gap is 16; clamped on 360 dp. |
| `profileTitleSize` | 32 | **36** | `[DERIVED]` 32 × 1.125 + R8 | **Deviation.** Kit `text.largeTitle` is 32. |
| `profileTitleGap` | 46 | **48** | `[KIT]` `space.8` | Restored. |
| `profileLabelSize` | 16 | **17** | `[KIT]` `text.headline` | Restored. |
| `profileLabelGap` | 12 | **16** | `[KIT]` `space.4` | Restored. |
| `profileAvatarIcon` | 42 | **46** | `[DERIVED]` 48 % of 96 | Derived from the overridden avatar. |
| `profileAddIcon` | 34 | **38** | `[DERIVED]` 40 % of 96 | Derived from the overridden avatar. |
| `profilePillHeight` | 44 | **48** | `[KIT]` `minTapTarget` | Restored. |
| `profilePillPadding` | 22 | **24** | `[KIT]` `space.6` | Restored. |
| `profilePillFont` | 15 | **16** | `[KIT]` `text.button` | Restored. |
| `profileTileRadius` | 18 | **14** | `[KIT]` `radius.card` | Restored. |

## 4. Flags and recommendations

1. **S37 avatar/title/gap exceed the kit.** This is a direct user instruction (R8), not a silent
   override. Recommendation: keep for the visual check, then compare on a phone. Revert
   `profileAvatarLarge` to 72 and `profileTitleSize` to 32 to return to the kit.
2. **`dockWidth` 367 dp is wider than a 360 dp phone.** It is only used by the S43 preview inside a
   `FittedBox`; the live dock is `Expanded` inside 28 dp side insets. No overflow occurs. Keep the
   kit number for the preview.
3. **`dockBottomMargin` 51.8 dp is a kit value but its use as a `SafeArea` minimum is an
   interpretation.** It reproduces the floating-dock proportion on the 412 dp kit frame. Check on a
   360 dp phone; if the gap reads too large, use the same percentage of height rather than a new
   number.
4. **`posterRailInset` was deleted, not renamed.** No screen references it; the 28 dp page inset is
   the kit value.
5. **No `[OBSERVED]` number became a token.** The audit found no remaining measured pixel constant.

## 5. Outcome

- All Phase 2.2 measured values that had a kit equivalent are reverted.
- The only deviations are the four S37 values the user explicitly asked to enlarge, recorded in
  `TUNE_LOG.md`, plus values derived from them.
- `flutter analyze` and the full test suite pass after the changes.
