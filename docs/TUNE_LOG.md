# MOVEXA tune log

Running record of direct visual instructions and the values they changed. Newest first.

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
