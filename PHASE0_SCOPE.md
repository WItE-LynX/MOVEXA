# Phase 0 scope — what is actually implemented

> This note describes `01_PROJECT/` as shipped. It is not a plan and not a claim of completeness.
> Every row is tagged and points at a real file/line.

## 1. Implemented

| Item | Detail | Tag | Source |
|---|---|---|---|
| App identity | Label `MOVEXA`, application id and namespace `com.lynxd.movexa`, Dart package `movexa`, scheme `movexa`. | [CONFIRMED] | `android/app/build.gradle:60-79`; `pubspec.yaml:1`; `android/app/src/main/AndroidManifest.xml:6-13` |
| Entry point | `main()` runs `MovexaApp`; `MaterialApp` title `MOVEXA`, dark theme, home `HomeScreen`. | [CONFIRMED] | `lib/main.dart:5-7`; `lib/app.dart:10-16` |
| Central config | Five placeholder keys: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `DISCORD_CLIENT_ID`, `ANILIST_CLIENT_ID`, `ANILIST_REDIRECT_URL`; all `REPLACE_ME`. | [CONFIRMED] | `lib/config/app_config.dart:16-20` |
| Service detection | `isPlaceholder`, `isSupabaseConfigured`, `isDiscordConfigured`, `isAniListConfigured`, `isConfigured(ServiceKind)`. | [CONFIRMED] | `lib/config/app_config.dart:28-56` |
| Full-screen gate | `ServiceGate` shows the child only when configured; otherwise `ServiceNotConfiguredScreen`. | [CONFIRMED] | `lib/core/services/service_gate.dart:10-29`, `56-148` |
| Inline gate | `ServiceGateInline` shows a “Not configured” card instead of the child. | [CONFIRMED] | `lib/core/services/service_gate.dart:32-54`, `150-201` |
| Status pill | `ServiceStatusPill` renders Configured / Not configured. | [CONFIRMED] | `lib/core/services/service_gate.dart:204-248` |
| Home screen | MOVEXA app bar, service status card, gated tracker row, settings entry. | [CONFIRMED] | `lib/features/home/home_screen.dart:9-113` |
| Settings root | Account/sync, connections, about; rows for Supabase, Discord, AniList, backup, pairing, signing. | [CONFIRMED] | `lib/features/settings/settings_screen.dart:13-129` |
| Settings sub-screens | Account/sync, backup, Discord, pair TV, signing info, tracker settings. | [CONFIRMED] | `lib/features/settings/` (6 files) |
| Theme | Dark Material 3 theme with the MOVEXA palette constants. | [CONFIRMED] | `lib/core/theme/app_theme.dart:3-62` |
| Signing wiring | Reads `android/key.properties`; validates four keys; falls back to debug signing when absent. | [CONFIRMED] | `android/app/build.gradle:28-58`, `81-106` |
| Signing example | `storeFile`, `storePassword`, `keyAlias`, `keyPassword`, all `REPLACE_ME`. | [CONFIRMED] | `android/key.properties.example:1-8` |
| Manifest | INTERNET permission; MainActivity with launcher and one `movexa://anilist-auth` filter; network security config. | [CONFIRMED] | `android/app/src/main/AndroidManifest.xml:4-47` |
| Network security | Cleartext disabled by default; loopback exceptions only. | [CONFIRMED] | `android/app/src/main/res/xml/network_security_config.xml` |
| Tests | Config placeholder tests and service-gate tests. | [CONFIRMED] | `test/app_config_test.dart`; `test/service_gate_test.dart` |
| Git ignore | Ignores `key.properties`, `*.jks`, `*.keystore`, build outputs. | [CONFIRMED] | `.gitignore` |

## 2. Deliberately not implemented

| Item | Why | Tag | Source |
|---|---|---|---|
| Real Supabase client/auth/sync | No project, no keys; feature gated. | [CONFIRMED] | `README.md:77-83`; `lib/config/app_config.dart:16-17` |
| Real Discord RPC | No application id; feature gated. | [CONFIRMED] | `README.md:77-83`; `lib/config/app_config.dart:18` |
| Real AniList OAuth | No client id/redirect; feature gated. | [CONFIRMED] | `README.md:77-83`; `lib/config/app_config.dart:19-20` |
| Other trackers (MAL, Simkl, MangaBaka) | Outside the Phase 0 five-key config. | [CONFIRMED] | `README.md:82-83` |
| Full home/search/detail/player/reader | Phase 0 is a scaffold only; these screens arrive in later phases. | [CONFIRMED] | `README.md:66-83` |
| Source ecosystems | Need external repo endpoints (U13). | [CONFIRMED] | `README.md:77-83`; `23_GAP_FILLS.md` C10 |
| Push/analytics/crash | Firebase deferred. | [CONFIRMED] | `README.md:77-83`; `19_BRANDING_DECISIONS.md` §3 |
| Production icon/splash | Deferred; the MOVEXA icon set is supplied in `07_ASSETS/`, not wired. | [CONFIRMED] | `README.md:80-81`; `07_ASSETS/ASSET_INDEX.md` |
| Real signing key | Lost; must be generated. | [CONFIRMED] | `09_BUILD_AND_SIGNING.md` §5 |

## 3. Build caveat

| Statement | Tag | Source |
|---|---|---|
| The Phase 0 host had no Flutter SDK. The scaffold was written by hand and was not compiled. | [CONFIRMED] | `README.md:59-64` |
| Gradle 8.14, AGP 8.11.1, Kotlin 2.2.20 and SDK 36 are configured but unverified by a build. | [CONFIRMED] | `android/build.gradle`; `android/settings.gradle`; `android/gradle/wrapper/gradle-wrapper.properties`; `README.md:59-64` |
| The first PC action must be `flutter pub get`, `flutter analyze`, `flutter test`, then a debug build. | [INFERRED] | `09_BUILD_AND_SIGNING.md` §4 |

## 4. What to preserve when extending

| Rule | Tag | Source |
|---|---|---|
| Keep the five service keys in `lib/config/app_config.dart`; do not scatter credentials. | [CONFIRMED] | `lib/config/app_config.dart:1-8` |
| Keep `ServiceGate` / `ServiceGateInline` as the only gate mechanism. | [CONFIRMED] | `lib/core/services/service_gate.dart:6-9` |
| Keep release signing wired to `android/key.properties`. | [CONFIRMED] | `android/app/build.gradle:28-58` |
| Do not add Firebase until a project exists. | [CONFIRMED] | `19_BRANDING_DECISIONS.md` §3 |
| Do not copy old identity into new code. | [CONFIRMED] | `13_DO_NOT_DO.md` §3 |
