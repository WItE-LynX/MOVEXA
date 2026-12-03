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

## Who’s watching backgrounds (CR-14, CR-26)

All 60 pictures under `user_assets/backgrounds` are bundled. Each was decoded, resized to 1080 px wide and re-encoded as WebP quality 80 by `tools/optimize_backgrounds.py`; the originals are untouched.
The set is 8,545,886 B (8.15 MB), under the 40 MB warning threshold. The full manifest is `docs/PROFILE_BACKGROUND_MANIFEST.json`.

| Bundled asset | Source file | Source px | Bundled px | Bytes |
|---|---|---|---|---|
| `assets/backgrounds/profile/profile_01.webp` | `0207ae28ff5d3955e7365b1e134840ca.jpg` | 736 × 731 | 1080 × 1073 | 83,474 |
| `assets/backgrounds/profile/profile_02.webp` | `0806c077023292785d1621d2f1b12fca.jpg` | 720 × 1280 | 1080 × 1920 | 147,726 |
| `assets/backgrounds/profile/profile_03.webp` | `0f2f4e7bbcdd47dc7af0a5b345d52725.jpg` | 736 × 1015 | 1080 × 1489 | 226,222 |
| `assets/backgrounds/profile/profile_04.webp` | `11725718b479da553dacf23b7083b85a.jpg` | 736 × 1104 | 1080 × 1620 | 50,782 |
| `assets/backgrounds/profile/profile_05.webp` | `1554e22c30672c8ab33b767ecbc00d26.jpg` | 510 × 770 | 1080 × 1631 | 221,864 |
| `assets/backgrounds/profile/profile_06.webp` | `15aa3cada7f68f1d09707f822e77392e.jpg` | 736 × 1304 | 1080 × 1913 | 71,898 |
| `assets/backgrounds/profile/profile_07.webp` | `1cffb4865f4c82beb1fadd11b781da41.jpg` | 735 × 725 | 1080 × 1065 | 160,910 |
| `assets/backgrounds/profile/profile_08.webp` | `2bb0c4b469609bb1fdf82b05b462f7f0.jpg` | 736 × 736 | 1080 × 1080 | 163,388 |
| `assets/backgrounds/profile/profile_09.webp` | `30259bd4c40a5f1d3d3aeb2c2911d115.jpg` | 736 × 1312 | 1080 × 1925 | 72,552 |
| `assets/backgrounds/profile/profile_10.webp` | `35a0bd3d6d983ae72f06e55abbaca0fb.jpg` | 675 × 1200 | 1080 × 1920 | 100,400 |
| `assets/backgrounds/profile/profile_11.webp` | `35e41062ca667ac602a51fb69702877b.jpg` | 736 × 736 | 1080 × 1080 | 61,022 |
| `assets/backgrounds/profile/profile_12.webp` | `39f4dbad95f1306dabf37946b0477814.jpg` | 736 × 1308 | 1080 × 1919 | 92,068 |
| `assets/backgrounds/profile/profile_13.webp` | `4c3ff2f5890003953d7330cdcfe824fd.jpg` | 736 × 920 | 1080 × 1350 | 64,108 |
| `assets/backgrounds/profile/profile_14.webp` | `4c73977a7db7be1029b7740c9554f368.jpg` | 735 × 678 | 1080 × 996 | 102,392 |
| `assets/backgrounds/profile/profile_15.webp` | `54664ddbb5dba6d15a24df65d5fa8796.jpg` | 736 × 973 | 1080 × 1428 | 324,664 |
| `assets/backgrounds/profile/profile_16.webp` | `5a6a8b198f1df3f7110d06305b360f25.jpg` | 736 × 1308 | 1080 × 1919 | 105,790 |
| `assets/backgrounds/profile/profile_17.webp` | `5fcec20054b5249b044850443ae27903.jpg` | 736 × 722 | 1080 × 1059 | 89,254 |
| `assets/backgrounds/profile/profile_18.webp` | `6312c5f18a2528178ee72dfa0b9c0f20.jpg` | 435 × 640 | 1080 × 1589 | 90,084 |
| `assets/backgrounds/profile/profile_19.webp` | `63b7414bbd61f17fa4cd08cd5932947d.jpg` | 735 × 798 | 1080 × 1173 | 136,990 |
| `assets/backgrounds/profile/profile_20.webp` | `63fecfa69089f7963a779ae0ba01b389.jpg` | 736 × 953 | 1080 × 1398 | 61,616 |
| `assets/backgrounds/profile/profile_21.webp` | `6b8abcfcfeeab629f5db456242715273.jpg` | 736 × 920 | 1080 × 1350 | 313,648 |
| `assets/backgrounds/profile/profile_22.webp` | `703a80d2e4bc0c46f2a923473f5aee29.jpg` | 736 × 950 | 1080 × 1394 | 113,128 |
| `assets/backgrounds/profile/profile_23.webp` | `70a5dffea6924b0deb224c3846a63aaa.jpg` | 640 × 640 | 1080 × 1080 | 111,242 |
| `assets/backgrounds/profile/profile_24.webp` | `734b329683abebb8379d2cd65dd00151.jpg` | 736 × 1308 | 1080 × 1919 | 350,710 |
| `assets/backgrounds/profile/profile_25.webp` | `7d3cbc3d41b46cacb8082b7efe940c4e.jpg` | 736 × 736 | 1080 × 1080 | 70,692 |
| `assets/backgrounds/profile/profile_26.webp` | `7e34d2880a7511617042b89f00877162.jpg` | 736 × 736 | 1080 × 1080 | 37,338 |
| `assets/backgrounds/profile/profile_27.webp` | `7f9f5ad2b9d3a7996984431e825b7839.jpg` | 736 × 731 | 1080 × 1073 | 154,838 |
| `assets/backgrounds/profile/profile_28.webp` | `808af579918580c661744fb38e9e3f4b.jpg` | 736 × 1308 | 1080 × 1919 | 34,826 |
| `assets/backgrounds/profile/profile_29.webp` | `8f28b810fe7aa91af549285254f1c41b.jpg` | 736 × 1308 | 1080 × 1919 | 70,650 |
| `assets/backgrounds/profile/profile_30.webp` | `904af8df6c69626a3154f8df848f57ac.jpg` | 675 × 1200 | 1080 × 1920 | 38,438 |
| `assets/backgrounds/profile/profile_31.webp` | `909589613aa4c6217a264b14b4d96899.jpg` | 736 × 1307 | 1080 × 1918 | 185,614 |
| `assets/backgrounds/profile/profile_32.webp` | `94746c46e1d64891754077eb7cdd33b4.jpg` | 736 × 981 | 1080 × 1440 | 312,976 |
| `assets/backgrounds/profile/profile_33.webp` | `977892588ddf1f0489eaeb7c640313d1.jpg` | 736 × 589 | 1080 × 864 | 60,856 |
| `assets/backgrounds/profile/profile_34.webp` | `9af7140463550067cdf6a0ffcf98f211.jpg` | 736 × 1308 | 1080 × 1919 | 156,840 |
| `assets/backgrounds/profile/profile_35.webp` | `9b24b31b94d45e58f712ceb20d57d3b3.jpg` | 736 × 981 | 1080 × 1440 | 237,544 |
| `assets/backgrounds/profile/profile_36.webp` | `a13268500f287db167d40e7885e55318.jpg` | 736 × 1271 | 1080 × 1865 | 10,176 |
| `assets/backgrounds/profile/profile_37.webp` | `a4cd1a2402e72e788feebd53e54125ef.jpg` | 736 × 981 | 1080 × 1440 | 295,110 |
| `assets/backgrounds/profile/profile_38.webp` | `a50f4d44bad4749b8f2fe096b6565bf2.jpg` | 736 × 973 | 1080 × 1428 | 271,858 |
| `assets/backgrounds/profile/profile_39.webp` | `a97d3bd22b506b9d1e430140f2cc753a.jpg` | 736 × 552 | 1080 × 810 | 24,132 |
| `assets/backgrounds/profile/profile_40.webp` | `ab53f1e0a978454af2564196a151bea3.jpg` | 735 × 972 | 1080 × 1428 | 149,878 |
| `assets/backgrounds/profile/profile_41.webp` | `adda3c1a952f0388058616e1e9314e5a.jpg` | 736 × 1308 | 1080 × 1919 | 124,520 |
| `assets/backgrounds/profile/profile_42.webp` | `addfad7dc6b0e0d86dfc36d7b01becb4.jpg` | 736 × 1277 | 1080 × 1874 | 144,978 |
| `assets/backgrounds/profile/profile_43.webp` | `adf11873bd8ad8aa74feecbee257c945.jpg` | 736 × 1308 | 1080 × 1919 | 94,082 |
| `assets/backgrounds/profile/profile_44.webp` | `ae3bf795ae5552e9532a8d726461a886.jpg` | 736 × 981 | 1080 × 1440 | 302,374 |
| `assets/backgrounds/profile/profile_45.webp` | `afc1c0fff6dfb2776ae2ec27eac420f8.jpg` | 644 × 969 | 1080 × 1625 | 341,158 |
| `assets/backgrounds/profile/profile_46.webp` | `b77bd5f58fba795a27b5cd5c49e15c14.jpg` | 736 × 736 | 1080 × 1080 | 113,652 |
| `assets/backgrounds/profile/profile_47.webp` | `bb76cb499b34cd4f646e2d9b7527f00f.jpg` | 736 × 981 | 1080 × 1440 | 118,836 |
| `assets/backgrounds/profile/profile_48.webp` | `bb8c2189be6e9164f1ba1040e1a8ba39.jpg` | 736 × 1472 | 1080 × 2160 | 590,092 |
| `assets/backgrounds/profile/profile_49.webp` | `c492fdb926fab0d4600546443c38cd10.jpg` | 736 × 1158 | 1080 × 1699 | 35,692 |
| `assets/backgrounds/profile/profile_50.webp` | `ca337c31a95db0a95e0d50275270b9c1.jpg` | 736 × 981 | 1080 × 1440 | 226,408 |
| `assets/backgrounds/profile/profile_51.webp` | `d085f4923280afc37d1bf011eb476aaf.jpg` | 736 × 1308 | 1080 × 1919 | 214,182 |
| `assets/backgrounds/profile/profile_52.webp` | `dd446132f1be9bcd79d12073b73a06ba.jpg` | 736 × 1472 | 1080 × 2160 | 100,334 |
| `assets/backgrounds/profile/profile_53.webp` | `de1e97415f19da42e37d3cce7f679971.jpg` | 620 × 1095 | 1080 × 1907 | 14,774 |
| `assets/backgrounds/profile/profile_54.webp` | `def922efcd4224a07ff2058d68c7b610.jpg` | 735 × 898 | 1080 × 1320 | 76,148 |
| `assets/backgrounds/profile/profile_55.webp` | `e25b58ed9b19d4ad82616c11fffabee0.jpg` | 736 × 1104 | 1080 × 1620 | 101,282 |
| `assets/backgrounds/profile/profile_56.webp` | `e34b7994d7a23738020a4ac8b31ac8d3.jpg` | 735 × 730 | 1080 × 1073 | 76,562 |
| `assets/backgrounds/profile/profile_57.webp` | `edad4c03d810cd7b26b6dec6663a7845.jpg` | 736 × 981 | 1080 × 1440 | 48,460 |
| `assets/backgrounds/profile/profile_58.webp` | `f319b66d5886d54f96292f10ea0ca8d4.jpg` | 736 × 1308 | 1080 × 1919 | 63,628 |
| `assets/backgrounds/profile/profile_59.webp` | `fd38ec75534515e4c2dd3127607906e2.jpg` | 735 × 1058 | 1080 × 1555 | 177,288 |
| `assets/backgrounds/profile/profile_60.webp` | `ffebccb0bdd6b170ddb584c8f9afe8e3.jpg` | 736 × 1308 | 1080 × 1919 | 153,738 |

## Streaming logos (CR-41)

All 78 supplied logo files (73 unique brands) are bundled as 256 px PNGs with transparency, optimized by `tools/optimize_streaming_logos.py`. The 21 `alternates-on-light` files are bundled as separate `_light` assets and used on the light theme. Originals are untouched in the read-only user folder. Mapping, tile policy and the five providers without a file are recorded in `docs/BATCH_A2_LOGO_MAP.md` and `D-TOK-76`.

| Asset | Source | Owner | Treatment | Bytes |
|---|---|---|---|---|
| `assets/streaming_logos/crunchyroll.png` | `user_assets/streaming_logos/crunchyroll.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 27,096 |
| `assets/streaming_logos/netflix.png` | `user_assets/streaming_logos/netflix.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 10,810 |
| `assets/streaming_logos/prime.png` | `user_assets/streaming_logos/amazon-prime-video.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 17,690 |
| `assets/streaming_logos/disney.png` | `user_assets/streaming_logos/disney-plus.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 22,392 |
| `assets/streaming_logos/hbo.png` | `user_assets/streaming_logos/hbo-max.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 20,574 |
| `assets/streaming_logos/apple.png` | `user_assets/streaming_logos/apple-tv.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 10,499 |
| `assets/streaming_logos/paramount.png` | `user_assets/streaming_logos/paramount-plus.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 32,255 |
| `assets/streaming_logos/acorn-tv.png` | `user_assets/streaming_logos/acorn-tv.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 12,393 |
| `assets/streaming_logos/amazon-mx-player.png` | `user_assets/streaming_logos/amazon-mx-player.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 9,110 |
| `assets/streaming_logos/arrow.png` | `user_assets/streaming_logos/arrow.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 9,829 |
| `assets/streaming_logos/arte.png` | `user_assets/streaming_logos/arte.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 8,691 |
| `assets/streaming_logos/artiflix.png` | `user_assets/streaming_logos/artiflix.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 12,593 |
| `assets/streaming_logos/artiflix_light.png` | `user_assets/streaming_logos/alternates-on-light/artiflix.png` | user-provided | 256 × 256 PNG, light-theme alternate | 16,247 |
| `assets/streaming_logos/artify.png` | `user_assets/streaming_logos/artify.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 12,710 |
| `assets/streaming_logos/bbc-iplayer.png` | `user_assets/streaming_logos/bbc-iplayer.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 10,459 |
| `assets/streaming_logos/bfi-player.png` | `user_assets/streaming_logos/bfi-player.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 5,894 |
| `assets/streaming_logos/bfi-player_light.png` | `user_assets/streaming_logos/alternates-on-light/bfi-player.png` | user-provided | 256 × 256 PNG, light-theme alternate | 7,562 |
| `assets/streaming_logos/bloodstream.png` | `user_assets/streaming_logos/bloodstream.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 57,146 |
| `assets/streaming_logos/brew.png` | `user_assets/streaming_logos/brew.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 15,546 |
| `assets/streaming_logos/brew_light.png` | `user_assets/streaming_logos/alternates-on-light/brew.png` | user-provided | 256 × 256 PNG, light-theme alternate | 9,913 |
| `assets/streaming_logos/broadwayhd.png` | `user_assets/streaming_logos/broadwayhd.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 20,505 |
| `assets/streaming_logos/caixaforum-plus.png` | `user_assets/streaming_logos/caixaforum-plus.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 6,517 |
| `assets/streaming_logos/caixaforum-plus_light.png` | `user_assets/streaming_logos/alternates-on-light/caixaforum-plus.png` | user-provided | 256 × 256 PNG, light-theme alternate | 9,380 |
| `assets/streaming_logos/channel-4.png` | `user_assets/streaming_logos/channel-4.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 6,280 |
| `assets/streaming_logos/channel-4-plus.png` | `user_assets/streaming_logos/channel-4-plus.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 7,158 |
| `assets/streaming_logos/channel-5.png` | `user_assets/streaming_logos/channel-5.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 8,816 |
| `assets/streaming_logos/cultpix.png` | `user_assets/streaming_logos/cultpix.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 7,451 |
| `assets/streaming_logos/curiosity-stream.png` | `user_assets/streaming_logos/curiosity-stream.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 15,639 |
| `assets/streaming_logos/curzon-home-cinema.png` | `user_assets/streaming_logos/curzon-home-cinema.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 7,961 |
| `assets/streaming_logos/dekkoo.png` | `user_assets/streaming_logos/dekkoo.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 17,689 |
| `assets/streaming_logos/discovery-plus.png` | `user_assets/streaming_logos/discovery-plus.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 15,041 |
| `assets/streaming_logos/docalliance-films-dafilms.png` | `user_assets/streaming_logos/docalliance-films-dafilms.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 13,396 |
| `assets/streaming_logos/docsville.png` | `user_assets/streaming_logos/docsville.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 16,034 |
| `assets/streaming_logos/docsville_light.png` | `user_assets/streaming_logos/alternates-on-light/docsville.png` | user-provided | 256 × 256 PNG, light-theme alternate | 17,098 |
| `assets/streaming_logos/eventive.png` | `user_assets/streaming_logos/eventive.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 6,710 |
| `assets/streaming_logos/filmtap.png` | `user_assets/streaming_logos/filmtap.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 5,615 |
| `assets/streaming_logos/filmtap_light.png` | `user_assets/streaming_logos/alternates-on-light/filmtap.png` | user-provided | 256 × 256 PNG, light-theme alternate | 7,070 |
| `assets/streaming_logos/filmzie.png` | `user_assets/streaming_logos/filmzie.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 5,220 |
| `assets/streaming_logos/filmzie_light.png` | `user_assets/streaming_logos/alternates-on-light/filmzie.png` | user-provided | 256 × 256 PNG, light-theme alternate | 5,225 |
| `assets/streaming_logos/flix-premiere.png` | `user_assets/streaming_logos/flix-premiere.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 20,125 |
| `assets/streaming_logos/flix-premiere_light.png` | `user_assets/streaming_logos/alternates-on-light/flix-premiere.png` | user-provided | 256 × 256 PNG, light-theme alternate | 30,148 |
| `assets/streaming_logos/found-tv.png` | `user_assets/streaming_logos/found-tv.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 14,876 |
| `assets/streaming_logos/found-tv_light.png` | `user_assets/streaming_logos/alternates-on-light/found-tv.png` | user-provided | 256 × 256 PNG, light-theme alternate | 19,126 |
| `assets/streaming_logos/guidedoc.png` | `user_assets/streaming_logos/guidedoc.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 12,938 |
| `assets/streaming_logos/hayu.png` | `user_assets/streaming_logos/hayu.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 9,503 |
| `assets/streaming_logos/hoichoi.png` | `user_assets/streaming_logos/hoichoi.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 12,705 |
| `assets/streaming_logos/itvx.png` | `user_assets/streaming_logos/itvx.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 14,683 |
| `assets/streaming_logos/itvx-premium.png` | `user_assets/streaming_logos/itvx-premium.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 16,975 |
| `assets/streaming_logos/jolt-film.png` | `user_assets/streaming_logos/jolt-film.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 3,263 |
| `assets/streaming_logos/jolt-film_light.png` | `user_assets/streaming_logos/alternates-on-light/jolt-film.png` | user-provided | 256 × 256 PNG, light-theme alternate | 3,922 |
| `assets/streaming_logos/justwatch-tv-plus.png` | `user_assets/streaming_logos/justwatch-tv-plus.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 12,884 |
| `assets/streaming_logos/justwatch-tv-plus_light.png` | `user_assets/streaming_logos/alternates-on-light/justwatch-tv-plus.png` | user-provided | 256 × 256 PNG, light-theme alternate | 11,623 |
| `assets/streaming_logos/kableone.png` | `user_assets/streaming_logos/kableone.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 9,863 |
| `assets/streaming_logos/kableone_light.png` | `user_assets/streaming_logos/alternates-on-light/kableone.png` | user-provided | 256 × 256 PNG, light-theme alternate | 11,134 |
| `assets/streaming_logos/klassiki.png` | `user_assets/streaming_logos/klassiki.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 16,404 |
| `assets/streaming_logos/kocowa.png` | `user_assets/streaming_logos/kocowa.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 9,282 |
| `assets/streaming_logos/magellan-tv.png` | `user_assets/streaming_logos/magellan-tv.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 13,024 |
| `assets/streaming_logos/movieme.png` | `user_assets/streaming_logos/movieme.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 12,741 |
| `assets/streaming_logos/moviesaints.png` | `user_assets/streaming_logos/moviesaints.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 11,520 |
| `assets/streaming_logos/moviesaints_light.png` | `user_assets/streaming_logos/alternates-on-light/moviesaints.png` | user-provided | 256 × 256 PNG, light-theme alternate | 13,548 |
| `assets/streaming_logos/mubi.png` | `user_assets/streaming_logos/mubi.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 12,417 |
| `assets/streaming_logos/now-tv.png` | `user_assets/streaming_logos/now-tv.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 13,232 |
| `assets/streaming_logos/now-tv-cinema.png` | `user_assets/streaming_logos/now-tv-cinema.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 16,276 |
| `assets/streaming_logos/paramount-plus-premium.png` | `user_assets/streaming_logos/paramount-plus-premium.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 34,700 |
| `assets/streaming_logos/pijama-films.png` | `user_assets/streaming_logos/pijama-films.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 9,971 |
| `assets/streaming_logos/pijama-films_light.png` | `user_assets/streaming_logos/alternates-on-light/pijama-films.png` | user-provided | 256 × 256 PNG, light-theme alternate | 11,400 |
| `assets/streaming_logos/plex.png` | `user_assets/streaming_logos/plex.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 10,994 |
| `assets/streaming_logos/pluto-tv.png` | `user_assets/streaming_logos/pluto-tv.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 15,104 |
| `assets/streaming_logos/rakuten-tv.png` | `user_assets/streaming_logos/rakuten-tv.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 15,861 |
| `assets/streaming_logos/revry.png` | `user_assets/streaming_logos/revry.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 10,506 |
| `assets/streaming_logos/revry_light.png` | `user_assets/streaming_logos/alternates-on-light/revry.png` | user-provided | 256 × 256 PNG, light-theme alternate | 9,954 |
| `assets/streaming_logos/runtime.png` | `user_assets/streaming_logos/runtime.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 10,196 |
| `assets/streaming_logos/runtime_light.png` | `user_assets/streaming_logos/alternates-on-light/runtime.png` | user-provided | 256 × 256 PNG, light-theme alternate | 10,860 |
| `assets/streaming_logos/s4c-clic.png` | `user_assets/streaming_logos/s4c-clic.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 10,680 |
| `assets/streaming_logos/s4c-clic_light.png` | `user_assets/streaming_logos/alternates-on-light/s4c-clic.png` | user-provided | 256 × 256 PNG, light-theme alternate | 11,389 |
| `assets/streaming_logos/shahid-vip.png` | `user_assets/streaming_logos/shahid-vip.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 11,295 |
| `assets/streaming_logos/shudder.png` | `user_assets/streaming_logos/shudder.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 15,059 |
| `assets/streaming_logos/sky-go.png` | `user_assets/streaming_logos/sky-go.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 14,034 |
| `assets/streaming_logos/stupid-co.png` | `user_assets/streaming_logos/stupid-co.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 18,906 |
| `assets/streaming_logos/stv-player.png` | `user_assets/streaming_logos/stv-player.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 13,578 |
| `assets/streaming_logos/sun-nxt.png` | `user_assets/streaming_logos/sun-nxt.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 9,843 |
| `assets/streaming_logos/sun-nxt_light.png` | `user_assets/streaming_logos/alternates-on-light/sun-nxt.png` | user-provided | 256 × 256 PNG, light-theme alternate | 9,862 |
| `assets/streaming_logos/takflix.png` | `user_assets/streaming_logos/takflix.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 14,584 |
| `assets/streaming_logos/true-story.png` | `user_assets/streaming_logos/true-story.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 6,837 |
| `assets/streaming_logos/true-story_light.png` | `user_assets/streaming_logos/alternates-on-light/true-story.png` | user-provided | 256 × 256 PNG, light-theme alternate | 6,944 |
| `assets/streaming_logos/tubi-tv.png` | `user_assets/streaming_logos/tubi-tv.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 6,545 |
| `assets/streaming_logos/uktv-play.png` | `user_assets/streaming_logos/uktv-play.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 6,581 |
| `assets/streaming_logos/univer-video.png` | `user_assets/streaming_logos/univer-video.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 9,551 |
| `assets/streaming_logos/univer-video_light.png` | `user_assets/streaming_logos/alternates-on-light/univer-video.png` | user-provided | 256 × 256 PNG, light-theme alternate | 10,831 |
| `assets/streaming_logos/w4free.png` | `user_assets/streaming_logos/w4free.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 5,705 |
| `assets/streaming_logos/w4free_light.png` | `user_assets/streaming_logos/alternates-on-light/w4free.png` | user-provided | 256 × 256 PNG, light-theme alternate | 6,411 |
| `assets/streaming_logos/wow-presents-plus.png` | `user_assets/streaming_logos/wow-presents-plus.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 19,549 |
| `assets/streaming_logos/youtube-free.png` | `user_assets/streaming_logos/youtube-free.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 14,641 |
| `assets/streaming_logos/youtube-premium.png` | `user_assets/streaming_logos/youtube-premium.png` | user-provided | 256 × 256 PNG, transparency, 12% tile padding | 9,829 |
| `assets/streaming_logos/manifest.json` | generated by the optimizer | derived | Provider/file mapping, dimensions, tone and byte sizes | 54,886 |


## Companion sprites (CR-42)

All 143 supplied companions are bundled as transparent PNG
sprite frames copied from the read-only user folder. Only frames referenced
by the 21 supplied clips plus the gallery preview are included. Free and
locked state, prices and the per-companion clip table are in
`docs/BATCH_A2_COMPANION_MAP.md`.

| Asset | Source | Owner | Treatment | Bytes |
|---|---|---|---|---|
| `assets/companions/hitori/` | `user_assets/companions/hitori_hitori-gotou/` | user-provided | 34 transparent PNG frames, preview frame07 | 488,206 |
| `assets/companions/dazai/` | `user_assets/companions/dazai_osamu-dazai/` | user-provided | 30 transparent PNG frames, preview frame10 | 426,588 |
| `assets/companions/gojo/` | `user_assets/companions/gojo_satoru-gojo/` | user-provided | 30 transparent PNG frames, preview frame01 | 395,452 |
| `assets/companions/bhkc3n31/` | `user_assets/companions/bhkc3n31_2b/` | user-provided | 16 transparent PNG frames, preview frame01 | 373,269 |
| `assets/companions/27wctn1s/` | `user_assets/companions/27wctn1s_abbie/` | user-provided | 16 transparent PNG frames, preview frame01 | 245,878 |
| `assets/companions/8uuqa7w8/` | `user_assets/companions/8uuqa7w8_adachi/` | user-provided | 16 transparent PNG frames, preview frame01 | 391,571 |
| `assets/companions/7g66bo5s/` | `user_assets/companions/7g66bo5s_aether/` | user-provided | 16 transparent PNG frames, preview frame01 | 404,198 |
| `assets/companions/6beonp6b/` | `user_assets/companions/6beonp6b_agnes-tachyon/` | user-provided | 16 transparent PNG frames, preview frame01 | 442,110 |
| `assets/companions/cpaqo9gc/` | `user_assets/companions/cpaqo9gc_airi-momoi/` | user-provided | 10 transparent PNG frames, preview frame01 | 243,621 |
| `assets/companions/b73ea1xo/` | `user_assets/companions/b73ea1xo_akame/` | user-provided | 11 transparent PNG frames, preview frame01 | 189,113 |
| `assets/companions/c2ow9rxl/` | `user_assets/companions/c2ow9rxl_alhaitham/` | user-provided | 16 transparent PNG frames, preview frame01 | 453,975 |
| `assets/companions/75nq6jws/` | `user_assets/companions/75nq6jws_amarah/` | user-provided | 12 transparent PNG frames, preview frame01 | 257,512 |
| `assets/companions/c3gk6hvg/` | `user_assets/companions/c3gk6hvg_aoi-mukou/` | user-provided | 16 transparent PNG frames, preview frame01 | 488,084 |
| `assets/companions/dm0y9sjp/` | `user_assets/companions/dm0y9sjp_argalia/` | user-provided | 16 transparent PNG frames, preview frame01 | 357,399 |
| `assets/companions/34rn0m2g/` | `user_assets/companions/34rn0m2g_arlecchino/` | user-provided | 12 transparent PNG frames, preview frame01 | 284,101 |
| `assets/companions/0z153ysp/` | `user_assets/companions/0z153ysp_asmodeus/` | user-provided | 16 transparent PNG frames, preview frame01 | 404,622 |
| `assets/companions/9spw9zc9/` | `user_assets/companions/9spw9zc9_aspen/` | user-provided | 16 transparent PNG frames, preview frame01 | 473,923 |
| `assets/companions/03w9te69/` | `user_assets/companions/03w9te69_aventurine/` | user-provided | 16 transparent PNG frames, preview frame01 | 435,840 |
| `assets/companions/9mbb6943/` | `user_assets/companions/9mbb6943_ayaka/` | user-provided | 16 transparent PNG frames, preview frame01 | 458,604 |
| `assets/companions/90x827ex/` | `user_assets/companions/90x827ex_aziraphale/` | user-provided | 24 transparent PNG frames, preview frame01 | 610,144 |
| `assets/companions/axor1fe7/` | `user_assets/companions/axor1fe7_black-forest-cookie/` | user-provided | 12 transparent PNG frames, preview frame01 | 324,766 |
| `assets/companions/9k9dv1w1/` | `user_assets/companions/9k9dv1w1_boothill/` | user-provided | 15 transparent PNG frames, preview frame01 | 436,042 |
| `assets/companions/961z25pz/` | `user_assets/companions/961z25pz_cat-xiao/` | user-provided | 16 transparent PNG frames, preview frame01 | 474,355 |
| `assets/companions/at19se6n/` | `user_assets/companions/at19se6n_chocola/` | user-provided | 24 transparent PNG frames, preview frame01 | 905,000 |
| `assets/companions/0fiejjug/` | `user_assets/companions/0fiejjug_chongyun/` | user-provided | 16 transparent PNG frames, preview frame01 | 442,063 |
| `assets/companions/0wswuwkm/` | `user_assets/companions/0wswuwkm_chuuya-nakahara/` | user-provided | 14 transparent PNG frames, preview frame01 | 350,037 |
| `assets/companions/3mex3osx/` | `user_assets/companions/3mex3osx_ciel-phantomhive/` | user-provided | 16 transparent PNG frames, preview frame01 | 304,235 |
| `assets/companions/447lup61/` | `user_assets/companions/447lup61_columbina/` | user-provided | 16 transparent PNG frames, preview frame01 | 281,983 |
| `assets/companions/2eexte8s/` | `user_assets/companions/2eexte8s_creationaran/` | user-provided | 24 transparent PNG frames, preview frame01 | 734,542 |
| `assets/companions/al435f92/` | `user_assets/companions/al435f92_crimson/` | user-provided | 16 transparent PNG frames, preview frame01 | 414,064 |
| `assets/companions/clr5lhxq/` | `user_assets/companions/clr5lhxq_crona/` | user-provided | 16 transparent PNG frames, preview frame01 | 319,254 |
| `assets/companions/729zd7mv/` | `user_assets/companions/729zd7mv_cyn/` | user-provided | 24 transparent PNG frames, preview frame01 | 504,671 |
| `assets/companions/aph8xjjb/` | `user_assets/companions/aph8xjjb_dante/` | user-provided | 18 transparent PNG frames, preview frame01 | 458,387 |
| `assets/companions/8edqr59f/` | `user_assets/companions/8edqr59f_demiam/` | user-provided | 24 transparent PNG frames, preview frame01 | 532,031 |
| `assets/companions/75o46cml/` | `user_assets/companions/75o46cml_don-quixote/` | user-provided | 16 transparent PNG frames, preview frame01 | 338,986 |
| `assets/companions/3d12pbo9/` | `user_assets/companions/3d12pbo9_emu-otori/` | user-provided | 10 transparent PNG frames, preview frame01 | 204,511 |
| `assets/companions/2vjxh556/` | `user_assets/companions/2vjxh556_faust/` | user-provided | 21 transparent PNG frames, preview frame01 | 385,282 |
| `assets/companions/9es8e060/` | `user_assets/companions/9es8e060_finland/` | user-provided | 16 transparent PNG frames, preview frame01 | 360,315 |
| `assets/companions/37erb6ip/` | `user_assets/companions/37erb6ip_fran/` | user-provided | 16 transparent PNG frames, preview frame01 | 318,483 |
| `assets/companions/2lnevuwg/` | `user_assets/companions/2lnevuwg_frostcircuit/` | user-provided | 16 transparent PNG frames, preview frame01 | 485,751 |
| `assets/companions/c49wq4ve/` | `user_assets/companions/c49wq4ve_fukase/` | user-provided | 14 transparent PNG frames, preview frame01 | 294,684 |
| `assets/companions/at5kdkgn/` | `user_assets/companions/at5kdkgn_genos/` | user-provided | 16 transparent PNG frames, preview frame01 | 380,590 |
| `assets/companions/d4zlnw3h/` | `user_assets/companions/d4zlnw3h_gerard-way/` | user-provided | 16 transparent PNG frames, preview frame01 | 229,939 |
| `assets/companions/88t2xxzi/` | `user_assets/companions/88t2xxzi_goro-akechi/` | user-provided | 16 transparent PNG frames, preview frame01 | 340,589 |
| `assets/companions/clmowc75/` | `user_assets/companions/clmowc75_hajime-hinata/` | user-provided | 13 transparent PNG frames, preview frame01 | 218,053 |
| `assets/companions/32yhgg97/` | `user_assets/companions/32yhgg97_hatsune-miku-alt/` | user-provided | 11 transparent PNG frames, preview frame01 | 294,509 |
| `assets/companions/b3h7wsjf/` | `user_assets/companions/b3h7wsjf_hokma/` | user-provided | 16 transparent PNG frames, preview frame01 | 333,342 |
| `assets/companions/bb9cdc0z/` | `user_assets/companions/bb9cdc0z_homura-akemi/` | user-provided | 16 transparent PNG frames, preview frame01 | 378,748 |
| `assets/companions/0uqzjxvq/` | `user_assets/companions/0uqzjxvq_hu-tao/` | user-provided | 16 transparent PNG frames, preview frame01 | 508,877 |
| `assets/companions/dud288m2/` | `user_assets/companions/dud288m2_iceland/` | user-provided | 16 transparent PNG frames, preview frame01 | 358,866 |
| `assets/companions/0oy95i4v/` | `user_assets/companions/0oy95i4v_ichigo-kurosaki/` | user-provided | 12 transparent PNG frames, preview frame01 | 213,895 |
| `assets/companions/1tv5d8p6/` | `user_assets/companions/1tv5d8p6_idk-s-oc/` | user-provided | 16 transparent PNG frames, preview frame01 | 283,206 |
| `assets/companions/9qge9at9/` | `user_assets/companions/9qge9at9_imported-mascot/` | user-provided | 12 transparent PNG frames, preview frame01 | 202,191 |
| `assets/companions/0i2hbquv/` | `user_assets/companions/0i2hbquv_itachi-uchiha/` | user-provided | 11 transparent PNG frames, preview frame01 | 207,433 |
| `assets/companions/52qw7y4b/` | `user_assets/companions/52qw7y4b_ivan/` | user-provided | 16 transparent PNG frames, preview frame01 | 246,865 |
| `assets/companions/2ba2nofq/` | `user_assets/companions/2ba2nofq_izaya-orihara/` | user-provided | 14 transparent PNG frames, preview frame01 | 271,358 |
| `assets/companions/3w1o82x1/` | `user_assets/companions/3w1o82x1_jeff-the-killer/` | user-provided | 16 transparent PNG frames, preview frame01 | 163,812 |
| `assets/companions/565eszsz/` | `user_assets/companions/565eszsz_jestyn/` | user-provided | 16 transparent PNG frames, preview frame01 | 359,255 |
| `assets/companions/bqgortjf/` | `user_assets/companions/bqgortjf_joker/` | user-provided | 16 transparent PNG frames, preview frame01 | 315,243 |
| `assets/companions/a7yc97dw/` | `user_assets/companions/a7yc97dw_jon/` | user-provided | 16 transparent PNG frames, preview frame01 | 441,464 |
| `assets/companions/8lvikxfv/` | `user_assets/companions/8lvikxfv_kai/` | user-provided | 11 transparent PNG frames, preview frame01 | 212,253 |
| `assets/companions/92yn75lf/` | `user_assets/companions/92yn75lf_kanade-yoisaki/` | user-provided | 13 transparent PNG frames, preview frame01 | 286,672 |
| `assets/companions/0napesyi/` | `user_assets/companions/0napesyi_kaworu-nagisa/` | user-provided | 11 transparent PNG frames, preview frame01 | 246,123 |
| `assets/companions/9p58o5j0/` | `user_assets/companions/9p58o5j0_kazuha/` | user-provided | 16 transparent PNG frames, preview frame01 | 427,027 |
| `assets/companions/6o6ollh8/` | `user_assets/companions/6o6ollh8_khol/` | user-provided | 12 transparent PNG frames, preview frame01 | 287,402 |
| `assets/companions/a09la317/` | `user_assets/companions/a09la317_killua-zoldyck/` | user-provided | 13 transparent PNG frames, preview frame01 | 276,468 |
| `assets/companions/1olf8c66/` | `user_assets/companions/1olf8c66_kim-soleum/` | user-provided | 11 transparent PNG frames, preview frame01 | 164,011 |
| `assets/companions/2a83kzr9/` | `user_assets/companions/2a83kzr9_klee/` | user-provided | 16 transparent PNG frames, preview frame01 | 518,297 |
| `assets/companions/e0fdkodu/` | `user_assets/companions/e0fdkodu_koujaku/` | user-provided | 16 transparent PNG frames, preview frame01 | 287,517 |
| `assets/companions/2bh4yae5/` | `user_assets/companions/2bh4yae5_kunikida-doppo/` | user-provided | 17 transparent PNG frames, preview frame01 | 366,976 |
| `assets/companions/53zfh3bb/` | `user_assets/companions/53zfh3bb_l/` | user-provided | 16 transparent PNG frames, preview frame01 | 330,415 |
| `assets/companions/9i877qqm/` | `user_assets/companions/9i877qqm_lacrimosa/` | user-provided | 24 transparent PNG frames, preview frame01 | 779,615 |
| `assets/companions/49gtfc3e/` | `user_assets/companions/49gtfc3e_laughing-jack/` | user-provided | 11 transparent PNG frames, preview frame01 | 171,159 |
| `assets/companions/7x5t12oc/` | `user_assets/companions/7x5t12oc_levi-ackerman/` | user-provided | 17 transparent PNG frames, preview frame01 | 259,476 |
| `assets/companions/d3pg1rbk/` | `user_assets/companions/d3pg1rbk_little-witch/` | user-provided | 7 transparent PNG frames, preview frame01 | 123,277 |
| `assets/companions/a5tyt3h3/` | `user_assets/companions/a5tyt3h3_lucifer/` | user-provided | 16 transparent PNG frames, preview frame01 | 409,527 |
| `assets/companions/6kmqcph4/` | `user_assets/companions/6kmqcph4_lumi-natus/` | user-provided | 24 transparent PNG frames, preview frame01 | 591,671 |
| `assets/companions/9i3quibw/` | `user_assets/companions/9i3quibw_mafuyu-asahina/` | user-provided | 13 transparent PNG frames, preview frame01 | 242,902 |
| `assets/companions/7cc4prms/` | `user_assets/companions/7cc4prms_mammon/` | user-provided | 24 transparent PNG frames, preview frame01 | 452,104 |
| `assets/companions/15upnurj/` | `user_assets/companions/15upnurj_mangle/` | user-provided | 16 transparent PNG frames, preview frame01 | 432,577 |
| `assets/companions/cjdb1a3p/` | `user_assets/companions/cjdb1a3p_manhattan-cafe/` | user-provided | 16 transparent PNG frames, preview frame01 | 389,993 |
| `assets/companions/0q74wp17/` | `user_assets/companions/0q74wp17_manju-cookie/` | user-provided | 16 transparent PNG frames, preview frame01 | 551,486 |
| `assets/companions/38slvsko/` | `user_assets/companions/38slvsko_masaomi-kida/` | user-provided | 16 transparent PNG frames, preview frame01 | 340,351 |
| `assets/companions/6knskmgb/` | `user_assets/companions/6knskmgb_megumi-fushiguro/` | user-provided | 16 transparent PNG frames, preview frame01 | 299,695 |
| `assets/companions/7emzv91f/` | `user_assets/companions/7emzv91f_michameji/` | user-provided | 17 transparent PNG frames, preview frame01 | 504,611 |
| `assets/companions/au60y5i7/` | `user_assets/companions/au60y5i7_mika/` | user-provided | 16 transparent PNG frames, preview frame01 | 386,031 |
| `assets/companions/dwsa04bz/` | `user_assets/companions/dwsa04bz_mini-artful/` | user-provided | 13 transparent PNG frames, preview frame01 | 299,539 |
| `assets/companions/drb55kko/` | `user_assets/companions/drb55kko_mizuki-akiyama/` | user-provided | 12 transparent PNG frames, preview frame01 | 294,957 |
| `assets/companions/cd6px9ph/` | `user_assets/companions/cd6px9ph_mochi/` | user-provided | 24 transparent PNG frames, preview frame01 | 447,821 |
| `assets/companions/355nhvyc/` | `user_assets/companions/355nhvyc_monika/` | user-provided | 21 transparent PNG frames, preview frame01 | 469,466 |
| `assets/companions/cws7b8pi/` | `user_assets/companions/cws7b8pi_mystic-flour-cookie/` | user-provided | 24 transparent PNG frames, preview frame01 | 932,509 |
| `assets/companions/dkx9rfub/` | `user_assets/companions/dkx9rfub_naruhoshi/` | user-provided | 16 transparent PNG frames, preview frame01 | 468,993 |
| `assets/companions/a00tfxiq/` | `user_assets/companions/a00tfxiq_nene-kusanagi/` | user-provided | 24 transparent PNG frames, preview frame01 | 584,940 |
| `assets/companions/b39es6m8/` | `user_assets/companions/b39es6m8_neuvillette/` | user-provided | 16 transparent PNG frames, preview frame01 | 550,331 |
| `assets/companions/dj2trrho/` | `user_assets/companions/dj2trrho_nezuko-kamado/` | user-provided | 24 transparent PNG frames, preview frame01 | 512,114 |
| `assets/companions/3h1mmi13/` | `user_assets/companions/3h1mmi13_nino-nakano/` | user-provided | 23 transparent PNG frames, preview frame01 | 795,222 |
| `assets/companions/16xux7jd/` | `user_assets/companions/16xux7jd_osage-chan/` | user-provided | 16 transparent PNG frames, preview frame01 | 186,442 |
| `assets/companions/cildshae/` | `user_assets/companions/cildshae_oxygen/` | user-provided | 13 transparent PNG frames, preview frame01 | 226,491 |
| `assets/companions/1kg5zkae/` | `user_assets/companions/1kg5zkae_paul-mccartney/` | user-provided | 16 transparent PNG frames, preview frame01 | 235,110 |
| `assets/companions/0ynfqcj7/` | `user_assets/companions/0ynfqcj7_pc-import-assistant/` | user-provided | 24 transparent PNG frames, preview frame01 | 497,850 |
| `assets/companions/8s02dlu7/` | `user_assets/companions/8s02dlu7_phil/` | user-provided | 16 transparent PNG frames, preview frame01 | 278,650 |
| `assets/companions/4r50grql/` | `user_assets/companions/4r50grql_razor/` | user-provided | 24 transparent PNG frames, preview frame01 | 587,641 |
| `assets/companions/c6bmxx28/` | `user_assets/companions/c6bmxx28_rem/` | user-provided | 16 transparent PNG frames, preview frame01 | 330,116 |
| `assets/companions/3euoe1tc/` | `user_assets/companions/3euoe1tc_ren/` | user-provided | 12 transparent PNG frames, preview frame01 | 256,126 |
| `assets/companions/0qpryifl/` | `user_assets/companions/0qpryifl_rin/` | user-provided | 12 transparent PNG frames, preview frame01 | 278,374 |
| `assets/companions/6ifs7sul/` | `user_assets/companions/6ifs7sul_roger/` | user-provided | 19 transparent PNG frames, preview frame01 | 280,208 |
| `assets/companions/0fixcib6/` | `user_assets/companions/0fixcib6_rov-s-oc/` | user-provided | 16 transparent PNG frames, preview frame01 | 467,708 |
| `assets/companions/clhgc1gc/` | `user_assets/companions/clhgc1gc_roxy-lalonde/` | user-provided | 14 transparent PNG frames, preview frame01 | 254,077 |
| `assets/companions/4v5z14fy/` | `user_assets/companions/4v5z14fy_ryoshu/` | user-provided | 16 transparent PNG frames, preview frame01 | 400,314 |
| `assets/companions/9okpjq94/` | `user_assets/companions/9okpjq94_saiki-kusuo/` | user-provided | 24 transparent PNG frames, preview frame01 | 566,665 |
| `assets/companions/aunvuivw/` | `user_assets/companions/aunvuivw_saitama/` | user-provided | 16 transparent PNG frames, preview frame01 | 282,211 |
| `assets/companions/1ni4pje5/` | `user_assets/companions/1ni4pje5_sasuke-uchiha/` | user-provided | 14 transparent PNG frames, preview frame01 | 276,920 |
| `assets/companions/96yrlulz/` | `user_assets/companions/96yrlulz_saturday/` | user-provided | 17 transparent PNG frames, preview frame01 | 270,712 |
| `assets/companions/d00k6rs4/` | `user_assets/companions/d00k6rs4_saya/` | user-provided | 24 transparent PNG frames, preview frame01 | 581,507 |
| `assets/companions/dq8tilm1/` | `user_assets/companions/dq8tilm1_sebastian-michaelis/` | user-provided | 11 transparent PNG frames, preview frame01 | 166,443 |
| `assets/companions/bsleh5lo/` | `user_assets/companions/bsleh5lo_serenity/` | user-provided | 21 transparent PNG frames, preview frame01 | 515,930 |
| `assets/companions/5tj1k1gc/` | `user_assets/companions/5tj1k1gc_shigeo-kageyama/` | user-provided | 24 transparent PNG frames, preview frame01 | 374,232 |
| `assets/companions/2bfcnxkd/` | `user_assets/companions/2bfcnxkd_shinobu-kocho/` | user-provided | 24 transparent PNG frames, preview frame01 | 354,137 |
| `assets/companions/55ih8syy/` | `user_assets/companions/55ih8syy_shizune/` | user-provided | 16 transparent PNG frames, preview frame01 | 282,880 |
| `assets/companions/3pkmexk7/` | `user_assets/companions/3pkmexk7_shizuo-heiwajima/` | user-provided | 11 transparent PNG frames, preview frame01 | 271,696 |
| `assets/companions/2ngjok8m/` | `user_assets/companions/2ngjok8m_shota-aizawa/` | user-provided | 24 transparent PNG frames, preview frame01 | 472,072 |
| `assets/companions/czal87k5/` | `user_assets/companions/czal87k5_sinclair/` | user-provided | 17 transparent PNG frames, preview frame01 | 347,161 |
| `assets/companions/83c13ijr/` | `user_assets/companions/83c13ijr_sivel/` | user-provided | 24 transparent PNG frames, preview frame01 | 362,619 |
| `assets/companions/4n4e7h9v/` | `user_assets/companions/4n4e7h9v_solivan-brugmansia/` | user-provided | 12 transparent PNG frames, preview frame01 | 269,867 |
| `assets/companions/d9pa2g1w/` | `user_assets/companions/d9pa2g1w_sonic/` | user-provided | 12 transparent PNG frames, preview frame01 | 205,865 |
| `assets/companions/5phrydg0/` | `user_assets/companions/5phrydg0_subaru-natsuki/` | user-provided | 24 transparent PNG frames, preview frame01 | 396,634 |
| `assets/companions/b3t1rusj/` | `user_assets/companions/b3t1rusj_tohru-adachi/` | user-provided | 11 transparent PNG frames, preview frame01 | 172,177 |
| `assets/companions/aqrhlmri/` | `user_assets/companions/aqrhlmri_tomoko-kuroki/` | user-provided | 16 transparent PNG frames, preview frame01 | 277,746 |
| `assets/companions/bqtw85sx/` | `user_assets/companions/bqtw85sx_trafalgar-law/` | user-provided | 11 transparent PNG frames, preview frame01 | 226,592 |
| `assets/companions/c0q66qcu/` | `user_assets/companions/c0q66qcu_tsukasa-yugi/` | user-provided | 16 transparent PNG frames, preview frame01 | 400,494 |
| `assets/companions/8x7cbm5r/` | `user_assets/companions/8x7cbm5r_ulquiorra-cifer/` | user-provided | 11 transparent PNG frames, preview frame01 | 270,615 |
| `assets/companions/6mp53ya4/` | `user_assets/companions/6mp53ya4_usagi/` | user-provided | 16 transparent PNG frames, preview frame01 | 295,224 |
| `assets/companions/anowvk76/` | `user_assets/companions/anowvk76_verg/` | user-provided | 16 transparent PNG frames, preview frame01 | 247,928 |
| `assets/companions/1xczwqd8/` | `user_assets/companions/1xczwqd8_vergil/` | user-provided | 16 transparent PNG frames, preview frame01 | 316,858 |
| `assets/companions/8rnkvkmp/` | `user_assets/companions/8rnkvkmp_wanex/` | user-provided | 21 transparent PNG frames, preview frame01 | 482,712 |
| `assets/companions/a9n8vt81/` | `user_assets/companions/a9n8vt81_webttore/` | user-provided | 16 transparent PNG frames, preview frame01 | 364,114 |
| `assets/companions/0cp7799x/` | `user_assets/companions/0cp7799x_xie-lian/` | user-provided | 16 transparent PNG frames, preview frame01 | 436,963 |
| `assets/companions/9ng4jt38/` | `user_assets/companions/9ng4jt38_yamitsuki/` | user-provided | 24 transparent PNG frames, preview frame01 | 355,827 |
| `assets/companions/4ruif1q4/` | `user_assets/companions/4ruif1q4_yeon-sieun/` | user-provided | 24 transparent PNG frames, preview frame01 | 464,700 |
| `assets/companions/8zfagv4u/` | `user_assets/companions/8zfagv4u_yukiyuki/` | user-provided | 24 transparent PNG frames, preview frame01 | 385,287 |
| `assets/companions/182lniqd/` | `user_assets/companions/182lniqd_yuri/` | user-provided | 21 transparent PNG frames, preview frame01 | 433,492 |
| `assets/companions/e007l1bj/` | `user_assets/companions/e007l1bj_zero-two/` | user-provided | 24 transparent PNG frames, preview frame01 | 656,610 |
| `assets/companions/4er9pvi9/` | `user_assets/companions/4er9pvi9_zhongli/` | user-provided | 16 transparent PNG frames, preview frame01 | 348,175 |

## Other assets

Existing icons, fonts and app-face previews keep their Phase 1–3 provenance
(see `docs/PHASE1_DECISIONS.md` P1-23). Content posters, covers, avatars and
backdrops in the mock catalogue are original gradients/initials and are not
copied third-party artwork.
