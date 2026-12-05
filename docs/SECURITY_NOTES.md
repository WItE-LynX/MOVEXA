# MOVEXA — security notes

**Updated:** 6 December 2026 (Batch A6)
**Scope:** TMDB credential, network boundary, data minimisation and release handling.
**Status:** living document; read before any release build.

## 1. Secrets

- The TMDB v4 Read Access Token lives only in `env/dev.json` on the development machine. The file
  is git-ignored and is injected at build time with
  `--dart-define-from-file=env/dev.json`. It is never read, printed, echoed, copied into a test
  fixture, committed, or shown in an error message.
- The committed sample `env/dev.example.json` contains a placeholder only.
- `.gitignore` covers `env/dev.json` and the pre-existing nonstandard token file. `git check-ignore`
  is the proof used in the batch trace.
- The token is sent as `Authorization: Bearer <token>` to `api.themoviedb.org`. It is never placed
  in a URL, query string, cache key, disk cache payload or analytics event.
- Error objects and log lines redact the Authorization header. A test fails if the configured token
  value could appear in an exception, `toString()` or debug log path.

## 2. Client-embedded keys are extractable

A key compiled into an Android app can be recovered from the APK by a determined attacker, even
when it is passed through `--dart-define`. The token is acceptable for development and a
non-commercial local build only.

**Before any public release**, route TMDB calls through a small backend proxy that holds the token,
applies per-install rate limits and returns only metadata. The app must not ship a production TMDB
token. This is recorded in the A6 ASK list and the handoff.

If a token is exposed: revoke it in the TMDB account, issue a new one, replace `env/dev.json`,
rebuild, and confirm no repository or log contains the old value.

## 3. Network boundary

- Exactly two TMDB hosts are allowed: `api.themoviedb.org` (metadata) and `image.tmdb.org` (images).
  HTTPS and the default port only. No redirect to another host, no credentials in the URL, no
  cleartext traffic.
- One network layer owns every request. A static test scans the app for other hosts and HTTP
  clients and fails the build.
- Requests contain no account, device identifier, local library title, watch history or user data.
  The app sends only public catalogue parameters (`language`, `region`, `page`, genre/country/
  language filters). `include_adult=false` on every discover/search call.
- No analytics, advertising, payment, crash-reporting or tracking SDK is added.
- AniList and the YouTube embed hosts remain allowlisted for the dormant code; AniList is not
  configured and makes no requests in Batch A6.

## 4. Data handling

- Only metadata and image URLs are stored. No TMDB content is persisted beyond 30 days; the cache
  purges any entry older than that even if its TTL is longer.
- Lists cache for at most 12 hours, details for at most 24 hours; stale-while-revalidate and a
  64 MB cap apply.
- No watch-provider data, JustWatch attribution, person profiles, avatars or user-generated content
  are fetched.
- Cast names and character names are public credit metadata; no person biography or image is stored.
- TMDB data is never used for AI training, bulk mirroring or a competing catalogue.

## 5. Terms and attribution

- TMDB is used for metadata and images only, free and non-commercial.
- About/Credits show the exact notice:
  "This product uses the TMDb API but is not endorsed or certified by TMDb."
- The logo comes only from `D:\MOVEXA\user_assets\tmdb_logo` and is never modified, redrawn or
  recoloured. If the renderer cannot display the supplied file, only the text notice ships and the
  logo is NEEDS-FILE.
- Re-read the TMDB terms before distribution or monetisation.

## 6. Build and signing rules

- No keystore, `key.properties` or signing secret is created by any batch step.
- `C:\MOVEXA_KEYS` is never read, listed, copied or modified.
- Release builds use debug signing only when the brief says so; a production signing decision is
  separate and owner-supplied.
- Logs from device checks are scrubbed of tokens, paths to `env/dev.json`, account names and
  personal data before they are written to `docs/`.

## 7. Tests and scans

- All TMDB tests use a fake HTTP client and hand-written fixtures; no real network in the test suite.
- Scans: token/key/env file absent from the repo and history; no host outside the allowlist; no
  provider/scraper/resolver/source system; no ad/payment SDK; no raw hex or font sizes outside the
  theme; 143 companion packages byte-identical.
- The final Batch A6 report records the scan commands and their output.
