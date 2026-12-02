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


## Other assets

Existing icons, fonts and app-face previews keep their Phase 1–3 provenance
(see `docs/PHASE1_DECISIONS.md` P1-23). Content posters, covers, avatars and
backdrops in the mock catalogue are original gradients/initials and are not
copied third-party artwork.
