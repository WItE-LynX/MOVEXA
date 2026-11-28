# MOVEXA tune log

Running record of direct visual instructions and the values they changed. Newest first.

## 2026-11-28 — Home hero full-bleed 50% (CR-03)

**Type:** USER-OVERRIDE (R8). CR-03 fixes the hero at half the screen and asks
for the quick tiles to sit immediately underneath. The kit height stays listed
so the change can be reverted.

| Item | Old value | New value | Kit value | How to revert |
|---|---|---|---|---|
| Home hero height | 416 dp fixed | **50% of screen height** (422 dp at 844 dp) | 416 dp (`AppSizes.heroHeight`) | `AppSizes.heroHeightFraction` → remove and use `heroHeight` |
| Hero page dots band | 36 dp separate band | **inside the hero**, 12 dp from its bottom | 36 dp (`heroDotsHeight`) | restore the old `Column` in `HeroCarousel` |
| Quick-tile top gap | 12 dp | **0 dp** | 12 dp (`space.3`) | `QuickActions` padding |
| Hero bottom fade | black 92% → black | **black → `palette.bg`** | `#0B0B0F` | `HeroCarousel` bottom gradient |

**Reason:** CR-03. The artwork now runs behind the status bar and the Home top
bar with no seam; the dots sit over the artwork instead of on a separate black
band so the hero reads as one full-bleed image. The bottom stop uses the theme
background, so AMOLED stays pure black.

## 2026-11-28 — Phase 4 S37 scale and dock glass (CR-02, CR-07)

**Type:** USER-OVERRIDE (R8). The reference asks for larger profile tiles and a
larger title on S37, and for a taller, more transparent glass dock. The kit
values stay listed so every change can be reverted.

| Item | Old value | New value | Kit value | How to revert |
|---|---|---|---|---|
| S37 avatar diameter | 96 dp | **112 dp** | 72 dp (`S37_Profile_picker.md` §7) | `AppSizes.profileAvatarLarge` |
| S37 title size | 36 sp | **40 sp** | 32 sp (`text.largeTitle`) | `AppSizes.profileTitleSize` |
| S37 title gap | 48 dp | **56 dp** | 48 dp (`space.8`) | `AppSizes.profileTitleGap` |
| S37 name label | 17 sp | **18 sp** | 17 sp (`text.headline`) | `AppSizes.profileLabelSize` |
| S37 avatar glyph | 46 dp | **52 dp** | — (derived from avatar) | `AppSizes.profileAvatarIcon` |
| S37 add glyph | 38 dp | **42 dp** | — (derived from avatar) | `AppSizes.profileAddIcon` |
| Dock height | 54.9 dp | **62 dp** (+12.9%) | 54.9 dp (`S43` dock) | `AppSizes.dockHeight` |
| Hamburger diameter | 45 dp | **51 dp** (+13.3%) | 45 dp (`S43` menu button) | `AppSizes.dockMenu` |
| Dock glyph | 24 dp | **27 dp** (+12.5%) | 24 dp (`icon.dock`) | `AppSizes.dockIcon` |
| Dock tint | `0xCC101013` | **`0xB3101013`** | `0xCC101013` | `AppColors.glassStrong` |
| Dock blur | 24 | **24** (unchanged kit base) | 24 (`blur.glass`) | `AppSizes.glassDockBlur` |
| Shell bottom inset | 112 dp | **124 dp** `[DERIVED]` | — | `AppSizes.shellBottomInset` |

**Reason:** direct user instruction (R8) plus the Zangetsu reference. The dock
and hamburger grow inside the 12–15% band; the tint drops from 80% to 70% so
the artwork reads through. `shellBottomInset` is derived from the taller dock
plus the existing bottom margin so the last card is never covered.

**Effect on narrow phones:** the 112 dp S37 tile plus Add still fit a 360 dp
content width with an 8 dp gap. The dock keeps its 367 dp kit width and the
taller 62 dp height, so the 124 dp inset covers dock + margin + 10 dp air.

## 2026-11-28 — S37 Who’s watching, Phase 2.2 carry-over

**Type:** USER-OVERRIDE (R8). The user asked for a larger avatar, more spacing, a larger title and a
larger bottom pill. The kit values are listed so the change can be reverted.

| Item | Old value | New value | Kit value | How to revert |
|---|---|---|---|---|
| Avatar diameter | 88 dp | **96 dp** | 72 dp (radius 36, `S37_Profile_picker.md` §7) | `AppSizes.profileAvatarLarge` |
| Tile gap | 18 dp fixed | **8–32 dp adaptive**, max `AppSpacing.x7` (32) | 16 dp (`S37` §7) | `AppSizes.profileTileGap` and the clamp in `profile_picker_screen.dart` |
| Title size | 32 sp | **36 sp** | 32 sp (`text.largeTitle`) | `AppSizes.profileTitleSize` |
| Title gap | 46 dp | **48 dp** | 48 dp (`space.8`) | `AppSizes.profileTitleGap` |
| Name label | 16 sp | **17 sp** | 17 sp (`text.headline`) | `AppSizes.profileLabelSize` |
| Label gap | 12 dp | **16 dp** | 16 dp (`space.4`) | `AppSizes.profileLabelGap` |
| Avatar glyph | 42 dp | **46 dp** | — (derived from avatar) | `AppSizes.profileAvatarIcon` |
| Add glyph | 34 dp | **38 dp** | — (derived from avatar) | `AppSizes.profileAddIcon` |
| Bottom pill height | 44 dp | **48 dp** | 48 dp (`minTapTarget`) | `AppSizes.profilePillHeight` |
| Bottom pill padding | 22 dp | **24 dp** | 24 dp (`space.6`) | `AppSizes.profilePillPadding` |
| Bottom pill label | 15 sp | **16 sp** | 16 sp (`text.button`) | `AppSizes.profilePillFont` |
| Tile ink radius | 18 dp | **14 dp** | 14 dp (`radius.card`) | `AppSizes.profileTileRadius` |

**Reason:** direct user instruction, R8. The screenshot reference has no S37 frame, so the kit is the
only numeric source and the override is recorded rather than hidden.

**Effect on narrow phones:** at 360 dp the three 96 dp tiles plus two 8 dp gaps fill the 304 dp content
width exactly. The gap grows to 32 dp on wider phones. Revert the avatar to 72 dp to restore the kit
gap of 16 dp without clamping.
