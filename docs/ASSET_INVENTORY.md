# Batch A2 — supplied asset inventory

**Date:** 1 December 2026; local additions updated 12 December 2026
**Sources:** `D:\MOVEXA\user_assets\` (read-only; nothing in this inventory was modified)
**Destination for optimised copies:** `D:\MOVEXA\app\assets\` via re-runnable scripts.

## Summary

| Folder | Files | Formats | Bytes | Notes |
|---|---:|---|---:|---|
| `icons` | 3 | PNG 1024 × 1024 | 2,816,641 | Launch / app-icon designs. `icon3_art_1024.png` is the white-and-red X and stays the default. `icon1` is the letter M; `icon2` is a purple dragon/phoenix swirl. |
| `backgrounds\Who's watching background images` | 60 | JPG | 6,819,765 | One level below `backgrounds`, not directly in it. Batch A already bundles all 60 as 1080 px WebP. |
| `streaming_logos` | 78 | PNG | 2,490,389 | Primary provider logos, transparent. |
| `streaming_logos\alternates-on-light` | 21 | PNG | 571,628 | Light-background variants for the same provider names. Total logos = 99. |
| `companions` | 2,756 | PNG, JSON, TXT, MD, CSV | 55,561,800 | 143 companion packages. 2,466 transparent PNG frames, 143 metadata JSON, 143 README.txt, plus library index/audit/ask files. |

Total supplied: **3,038 files, 68,262,223 bytes (≈65.1 MiB)**.

## Icons

| File | Bytes | Design | Use |
|---|---:|---|---|
| `icon3_art_1024.png` | 263,850 | X: white strokes with a red swoosh on black | Default design; launch animation V3 X |
| `icon1_art_1024.png` | 553,738 | Stylised M in orange/pink gradient | Selectable design |
| `icon2_art_1024.png` | 1,999,053 | Purple dragon/phoenix circular artwork | Selectable design |

## Backgrounds

- 60 JPG files, 6,819,765 bytes.
- Location: `user_assets\backgrounds\Who's watching background images\`.
- Batch A optimiser already converts every file to 1080 px WebP q80, regenerates the manifest and keeps the originals untouched.

## Streaming logos

**Primary (78):**
`acorn-tv`, `amazon-mx-player`, `amazon-prime-video`, `apple-tv`, `apple`, `arrow`, `arte`, `artiflix`, `artify`, `bbc-iplayer`, `bfi-player`, `bloodstream`, `brew`, `broadwayhd`, `caixaforum-plus`, `channel-4-plus`, `channel-4`, `channel-5`, `crunchyroll`, `cultpix`, `curiosity-stream`, `curzon-home-cinema`, `dekkoo`, `discovery-plus`, `disney-plus`, `disney`, `docalliance-films-dafilms`, `docsville`, `eventive`, `filmtap`, `filmzie`, `flix-premiere`, `found-tv`, `guidedoc`, `hayu`, `hbo-max`, `hbo`, `hoichoi`, `itvx-premium`, `itvx`, `jolt-film`, `justwatch-tv-plus`, `kableone`, `klassiki`, `kocowa`, `magellan-tv`, `movieme`, `moviesaints`, `mubi`, `netflix`, `now-tv-cinema`, `now-tv`, `paramount-plus-premium`, `paramount-plus`, `paramount`, `pijama-films`, `plex`, `pluto-tv`, `prime`, `rakuten-tv`, `revry`, `runtime`, `s4c-clic`, `shahid-vip`, `shudder`, `sky-go`, `stupid-co`, `stv-player`, `sun-nxt`, `takflix`, `true-story`, `tubi-tv`, `uktv-play`, `univer-video`, `w4free`, `wow-presents-plus`, `youtube-free`, `youtube-premium`.

**Light variants (21):**
`artiflix`, `bfi-player`, `brew`, `caixaforum-plus`, `docsville`, `filmtap`, `filmzie`, `flix-premiere`, `found-tv`, `jolt-film`, `justwatch-tv-plus`, `kableone`, `moviesaints`, `pijama-films`, `revry`, `runtime`, `s4c-clic`, `sun-nxt`, `true-story`, `univer-video`, `w4free`.

Brand families that share a name stem (`apple`/`apple-tv`, `disney`/`disney-plus`, `hbo`/`hbo-max`, `itvx`/`itvx-premium`, `channel-4`/`channel-4-plus`, `now-tv`/`now-tv-cinema`, `paramount`/`paramount-plus`/`paramount-plus-premium`, `youtube-free`/`youtube-premium`) are kept separate; CR-41 mapping decides which file represents which provider.

## Companions

- **146 packages**, one folder per companion: `<id>_<slug>/`.
- Each package: `README.txt`, `<id>.json` (format version 1), `<id>_frames/frame01.png …`.
- **2,530 PNG frames**, 7 to 46 per companion; 21 named clips per companion.
- Canvas: 143 packs at 144 × 144 px (140 imported + local Sassy/Xeia/Konoha); 3 originals (Hitori, Dazai, Gojo) at 128 × 128 px.
- Display intent from the README: 120 px standing height desktop / 96 px mobile.
- Rights note: the READMEs mark the imported packs as fan-made, personal use only. The library `_ASK_LIST.md` says all 146 are currently Free / 0 tokens by inference and that token prices and commercial rights are unconfirmed. See A8 (Sassy), A9 (Xeia) and A10 (Konoha) for the local recolour notes.
- `_ASK_LIST.md` items A1–A3 are carried into the Batch A2 ASK list; CR-42's product rule (first free, later ones locked in release) is implemented as asked, with mock prices logged as decisions.

## Constraints and risks

1. **Phone storage is tight:** 1.2 GB free of 52 GB on `/data` (98 % used). Profile/release installs must clean old APKs and test files first.
2. **Companions add 55.6 MB of PNG frames.** They must be loaded per active companion, decoded at display size and never all at once.
3. **99 logo files vs. 78 primary names** — 21 light variants map to existing providers; no provider is invented from a variant alone.
4. **Rights:** official streaming logos are user-supplied; the app must not draw or imitate any logo. Companion art is user-supplied fan art; commercial sale is unconfirmed.
5. **No network** is used to fetch any asset.
