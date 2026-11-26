# MOVEXA

**Your Gateway to Endless Fantasies**

This is the Phase 0 scaffold for the MOVEXA rebuild. It contains the new app
identity, one central service-configuration file, graceful “Not configured”
gating, and release-signing wiring.

## Identity

| Item | Value |
|---|---|
| App name | `MOVEXA` |
| Android application id | `com.lynxd.movexa` |
| Android namespace | `com.lynxd.movexa` |
| Dart package | `movexa` |
| Deep-link scheme | `movexa` |

## Central service configuration

All external-service credentials live in one file:

`lib/config/app_config.dart`

Phase 0 placeholders:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `DISCORD_CLIENT_ID`
- `ANILIST_CLIENT_ID`
- `ANILIST_REDIRECT_URL`

Every value is `REPLACE_ME`. No real secret is stored in this repository.
Features that need a service check `AppConfig.isConfigured(...)` first and show
a “Not configured” state instead of calling the service.

## Release signing

The Gradle build reads `android/key.properties` when it exists:

- `storeFile`
- `storePassword`
- `keyAlias`
- `keyPassword`

Do **not** commit the real file. Start from the example:

```bash
cp android/key.properties.example android/key.properties
```

Then fill in your own values locally. `android/key.properties`, `*.jks` and
`*.keystore` are ignored by Git.

If `android/key.properties` is absent, release builds fall back to debug
signing so the scaffold remains buildable. Create the file before producing a
production release.

## Build notes

The Phase 0 host did not have a Flutter SDK installed, so this scaffold was
created by hand and was not compiled. Set `flutter.sdk` in
`android/local.properties` (see `android/local.properties.example`) or export
`FLUTTER_ROOT`, then run the usual Flutter commands.

## Scope

Implemented in Phase 0:

- New MOVEXA identity and package id
- Central placeholder configuration
- Reusable full-screen and inline service gates
- Settings entry points for Supabase, Discord and AniList
- Local backup remains available; cloud backup is gated by Supabase
- Release-signing wiring and example properties file

Deferred to later phases:

- Real service clients, OAuth flows, tracker sync, cloud backup and TV pairing
- Push, analytics and crash-reporting integrations
- Production icon and splash artwork
- Other service credentials (for example TMDB, OpenSubtitles and the additional
  trackers) that are outside the Phase 0 five-key config
