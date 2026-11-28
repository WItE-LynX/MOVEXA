# MOVEXA asset index — Phase 4

App-side index of every supplied (user-provided) asset bundled by the work copy.
The kit handoff index remains read-only at
`D:\MOVEXA\MOVEXA_HANDOFF\07_ASSETS\ASSET_INDEX.md`; this file records only what
the app actually packages.

## Brand mark (CR-06)

| Asset | Source | Owner | Treatment | Size |
|---|---|---|---|---|
| `assets/branding/logo.png` | `user_assets/icons/icon3_art_1024.png` | user-provided | Trimmed to the red X, 8% transparent padding, 512 × 512 PNG | 84,002 B |
| `android/app/src/main/res/mipmap-mdpi/ic_launcher.png` | same | user-provided (derived) | Legacy square, dark `#0B0B0F` field | 48 × 48 |
| `android/app/src/main/res/mipmap-hdpi/ic_launcher.png` | same | user-provided (derived) | Legacy square | 72 × 72 |
| `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png` | same | user-provided (derived) | Legacy square | 96 × 96 |
| `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png` | same | user-provided (derived) | Legacy square | 144 × 144 |
| `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` | same | user-provided (derived) | Legacy square | 192 × 192 |
| `android/app/src/main/res/mipmap-*/ic_launcher_round.png` | same | user-provided (derived) | Round field | 48–192 |
| `android/app/src/main/res/mipmap-*/ic_launcher_foreground.png` | same | user-provided (derived) | Adaptive foreground, 108 dp canvas, mark at 60% | 108–432 |
| `android/app/src/main/res/mipmap-*/ic_launcher_monochrome.png` | same | user-provided (derived) | Themed/monochrome silhouette from red pixels | 108–432 |
| `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` | — | derived | Adaptive icon: background colour, foreground, monochrome | — |
| `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml` | — | derived | Adaptive round icon | — |

`icon1_art_1024.png` (orange M) and `icon2_art_1024.png` (purple dragon) are not
bundled. They remain in the read-only user-asset folder.

## Who’s watching backgrounds (CR-14)

All twenty files are user-provided. Each was decoded, resized to 1080 px wide,
and re-encoded as progressive JPEG quality 80. The set is 4,508,836 B (4.3 MB),
under the 20-file / 25 MB budget. The full manifest is
`docs/PROFILE_BACKGROUND_MANIFEST.json`.

The read-only user folder currently contains 30 pictures, not 29 as the change
request estimated. All 30 were considered; the twenty with the largest pixel
area were bundled and the other ten are listed below.

| Bundled asset | Source file | Source px | Bundled px | Bytes |
|---|---|---|---|---|
| `assets/backgrounds/profile/profile_01.jpg` | `bb8c2189be6e9164f1ba1040e1a8ba39.jpg` | 736 × 1472 | 1080 × 2160 | 657,091 |
| `assets/backgrounds/profile/profile_02.jpg` | `dd446132f1be9bcd79d12073b73a06ba.jpg` | 736 × 1472 | 1080 × 2160 | 183,865 |
| `assets/backgrounds/profile/profile_03.jpg` | `30259bd4c40a5f1d3d3aeb2c2911d115.jpg` | 736 × 1312 | 1080 × 1925 | 147,687 |
| `assets/backgrounds/profile/profile_04.jpg` | `ffebccb0bdd6b170ddb584c8f9afe8e3.jpg` | 736 × 1308 | 1080 × 1919 | 262,117 |
| `assets/backgrounds/profile/profile_05.jpg` | `9af7140463550067cdf6a0ffcf98f211.jpg` | 736 × 1308 | 1080 × 1919 | 239,741 |
| `assets/backgrounds/profile/profile_06.jpg` | `adda3c1a952f0388058616e1e9314e5a.jpg` | 736 × 1308 | 1080 × 1919 | 241,804 |
| `assets/backgrounds/profile/profile_07.jpg` | `39f4dbad95f1306dabf37946b0477814.jpg` | 736 × 1308 | 1080 × 1919 | 174,282 |
| `assets/backgrounds/profile/profile_08.jpg` | `5a6a8b198f1df3f7110d06305b360f25.jpg` | 736 × 1308 | 1080 × 1919 | 186,646 |
| `assets/backgrounds/profile/profile_09.jpg` | `808af579918580c661744fb38e9e3f4b.jpg` | 736 × 1308 | 1080 × 1919 | 83,102 |
| `assets/backgrounds/profile/profile_10.jpg` | `909589613aa4c6217a264b14b4d96899.jpg` | 736 × 1307 | 1080 × 1918 | 280,850 |
| `assets/backgrounds/profile/profile_11.jpg` | `addfad7dc6b0e0d86dfc36d7b01becb4.jpg` | 736 × 1277 | 1080 × 1874 | 255,814 |
| `assets/backgrounds/profile/profile_12.jpg` | `a13268500f287db167d40e7885e55318.jpg` | 736 × 1271 | 1080 × 1865 | 31,554 |
| `assets/backgrounds/profile/profile_13.jpg` | `c492fdb926fab0d4600546443c38cd10.jpg` | 736 × 1158 | 1080 × 1699 | 86,386 |
| `assets/backgrounds/profile/profile_14.jpg` | `11725718b479da553dacf23b7083b85a.jpg` | 736 × 1104 | 1080 × 1620 | 88,320 |
| `assets/backgrounds/profile/profile_15.jpg` | `35a0bd3d6d983ae72f06e55abbaca0fb.jpg` | 675 × 1200 | 1080 × 1920 | 195,549 |
| `assets/backgrounds/profile/profile_16.jpg` | `904af8df6c69626a3154f8df848f57ac.jpg` | 675 × 1200 | 1080 × 1920 | 89,959 |
| `assets/backgrounds/profile/profile_17.jpg` | `a4cd1a2402e72e788feebd53e54125ef.jpg` | 736 × 981 | 1080 × 1440 | 331,563 |
| `assets/backgrounds/profile/profile_18.jpg` | `94746c46e1d64891754077eb7cdd33b4.jpg` | 736 × 981 | 1080 × 1440 | 356,260 |
| `assets/backgrounds/profile/profile_19.jpg` | `ae3bf795ae5552e9532a8d726461a886.jpg` | 736 × 981 | 1080 × 1440 | 342,453 |
| `assets/backgrounds/profile/profile_20.jpg` | `9b24b31b94d45e58f712ceb20d57d3b3.jpg` | 736 × 981 | 1080 × 1440 | 273,793 |

### Not bundled (listed, not deleted)

Ten supplied pictures are outside the twenty-file budget. They remain in the
read-only user folder and can be swapped in later by adding an `ASSET_INDEX`
row and a `profileBackgroundAssets` entry.

| Source file | Source px | Bytes |
|---|---|---|
| `ca337c31a95db0a95e0d50275270b9c1.jpg` | 736 × 981 | 152,891 |
| `edad4c03d810cd7b26b6dec6663a7845.jpg` | 736 × 981 | 43,388 |
| `a50f4d44bad4749b8f2fe096b6565bf2.jpg` | 736 × 973 | 197,292 |
| `ab53f1e0a978454af2564196a151bea3.jpg` | 735 × 972 | 107,336 |
| `de1e97415f19da42e37d3cce7f679971.jpg` | 620 × 1095 | 15,813 |
| `6b8abcfcfeeab629f5db456242715273.jpg` | 736 × 920 | 212,354 |
| `afc1c0fff6dfb2776ae2ec27eac420f8.jpg` | 644 × 969 | 177,973 |
| `e34b7994d7a23738020a4ac8b31ac8d3.jpg` | 735 × 730 | 63,097 |
| `1554e22c30672c8ab33b767ecbc00d26.jpg` | 510 × 770 | 104,689 |
| `6312c5f18a2528178ee72dfa0b9c0f20.jpg` | 435 × 640 | 40,462 |

## Other assets

Existing icons, fonts and app-face previews keep their Phase 1–3 provenance
(see `docs/PHASE1_DECISIONS.md` P1-23). Content posters, covers, avatars and
backdrops in the mock catalogue are original gradients/initials and are not
copied third-party artwork.
