# MOVEXA — License Inventory & GPL Compliance Checklist

Last updated: 2026-12-18

MOVEXA is distributed under **GPL-3.0** as a combined work (see `LICENSE` and
`NOTICE.md`). This document records what is included, what licence applies, and
how the obligations are met.

## 1. Components

| Component | Where | Licence | Compliance action |
| --- | --- | --- | --- |
| MOVEXA original code | `lib/`, `android/app/src/main/kotlin/com/lynxd/` | GPL-3.0 | `LICENSE`, source published at release tag |
| CloudStream extension API | Gradle dependency `com.github.recloudstream.cloudstream:library-jvm` (`android/app/build.gradle`) | GPL-3.0 | Notices in `NOTICE.md`, full source public (combined work GPL-3.0) |
| CloudStream-compatible shims | `com.lagradost.cloudstream3.*`, `com.lynxd.movexa.extensions.CloudStream*` | GPL-3.0 combined work | Attribution restored in file headers + `NOTICE.md` |
| Zangetsu-derived host files | `CloudStreamApp.kt`, `DataStore.kt`, `CloudflareKiller.kt`, `CloudStreamHlsFilter.kt`, `CloudStreamHost.kt`, `CloudStreamNetwork.kt`, `eu.kanade.tachiyomi.network.interceptor.Interceptors.kt` | See note below | Attribution headers restored; credited in `NOTICE.md` |
| Mihon / Tachiyomi / Aniyomi compatibility layer | `android/app/src/main/kotlin/eu/kanade/tachiyomi/**` | Apache-2.0 | `LICENSE-Apache-2.0.txt`, `assets/licenses/LICENSE-Apache-2.0.txt` |
| MPL-2.0 licence text | `LICENSE-MPL-2.0.txt`, `assets/licenses/LICENSE-MPL-2.0.txt` | MPL-2.0 | Kept for historical/provenance notice; Zangetsu repo as a whole is GPL-3.0 |
| Anime4K v4.0.1 shaders | `assets/shaders/anime4k/` | MIT (bloc97) | Noted in `NOTICE.md` |
| XLSR 4x upscaler model | `assets/models/xlsr.tflite` | BSD-3-Clause | `assets/licenses/XLSR_LICENSE.txt` |
| TensorFlow Lite / LiteRT runtime | Android dependency | Apache-2.0 | `assets/licenses/TFLITE_LICENSE.txt` |
| Lucide icons | `assets/icons/` | ISC | `assets/licenses/LUCIDE_LICENSE.txt` |
| Inter / Nunito / Noto Sans fonts | `assets/fonts/` | SIL OFL 1.1 | `assets/licenses/FONT_NOTICE.txt` |
| QuickJS / `flutter_js` | `pubspec.yaml` (`flutter_js ^0.8.7`) | MIT | Noted in `NOTICE.md` and `assets/licenses/THIRD_PARTY_NOTICES.txt` |
| PointyCastle | `pubspec.yaml` (`pointycastle ^3.9.1`) | MIT | Noted in `NOTICE.md` and `assets/licenses/THIRD_PARTY_NOTICES.txt` |
| Flutter packages | `pubspec.lock` | Various (registry) | Shown in-app via `showLicensePage` |
| TMDB metadata | runtime API | TMDB terms | Attribution in About + Contributors screens |

### Note on Zangetsu and "MPL-2.0"

Some MOVEXA source comments originally described ported files as "MPL-2.0".
The Zangetsu repository's own `NOTICE.md` states that, because it bundles the
CloudStream `library` (GPL-3.0), **Zangetsu as a combined work is licensed
under GPL-3.0**. The Zangetsu repository also ships `LICENSE-MPL-2.0.txt` and
`LICENSE-Apache-2.0.txt`. To stay safe, MOVEXA:

1. keeps the MPL-2.0 text bundled and listed in-app;
2. credits Zangetsu (GPL-3.0) in `NOTICE.md`; and
3. distributes the whole combined work under GPL-3.0 with complete source.

## 2. GPL-3.0 obligations — how MOVEXA meets them

| Obligation | How |
| --- | --- |
| Provide licence text | `LICENSE` (GPL-3.0) at repo root; bundled in app and readable from Contributors and About |
| State copyright + no warranty | Copyright line in `LICENSE`/`NOTICE.md`/README; GPL warranty disclaimer in `LICENSE` |
| Publish complete corresponding source | Public repo `WItE-LynX/MOVEXA`; every release tag matches the published APK; `BUILDING.md` gives build instructions |
| Keep copyright notices of third parties | Restored Kotlin headers; `NOTICE.md`; `assets/licenses/THIRD_PARTY_NOTICES.txt` |
| Mark modifications | Modified Zangetsu/CloudStream-derived files keep attribution + MOVEXA adaptation notes; `NOTICE.md` |
| No additional restrictions | No DRM/anti-tamper or licence restrictions added |
| Source available to recipients | GitHub repo + release tags + in-app Source code link |

## 3. Release-time checklist

- [ ] `LICENSE`, `NOTICE.md`, `LICENSE-MPL-2.0.txt`, `LICENSE-Apache-2.0.txt` present at root
- [ ] `assets/licenses/` contains GPL-3.0, MPL-2.0, Apache-2.0, third-party notices, font/icon/model/TFLite licences
- [ ] `pubspec.yaml` lists all licence assets
- [ ] Contributors screen lists GPL-3.0, MPL-2.0, Apache-2.0, third-party notices
- [ ] About screen has the Source code link and licence entry
- [ ] Kotlin headers for Zangetsu/CloudStream-derived files present
- [ ] No secrets in repo or history (`env/dev.json`, `android/key.properties`, `google-services.json`, keystores, `visual_ref/`)
- [ ] Release tag pushed with the exact APK source
- [ ] GitHub Release assets + SHA-256 published
- [ ] Codeberg mirror updated
- [ ] Website source link points to the repo
- [ ] In-app "Check for updates" works (GitHub + Codeberg fallback)
