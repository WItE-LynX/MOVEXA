# Batch B — notes (not started)

**Status:** NOT STARTED. Batch A5 stops at the close-out below. No Batch B code, route, backend,
schema, install flow or network change is in this tree.

## Carried into Batch B

| Item | Why it is deferred | Guardrail for Batch B |
|---|---|---|
| Source repository/extension installation | A5 builds only the S16 visual shell and empty state; installing remote code needs a separate security and legal design. | New CR, threat model, explicit owner approval; never bundle a scraper/resolver or auto-update remote code. |
| Local video picker/player | Owner overrode the local-video part of the original CR-72 scope. | Build only after a new decision; do not attach it to Sources silently. |
| Accounts, sign-in and profile sync | Tokens/Premium are gone, but accounts were always a Batch B backend item. | No paid entitlement may return with accounts; the product stays free. |
| Comments backend, moderation, likes counts | Release keeps local liked state and the designed empty comments state; no fake production data. | Moderation, rate limits and reporting contract must land with the backend. |
| Notification delivery | S14 uses debug/profile fixtures; release has no fake inbox. | Backend contract plus Kids Mode and preference filtering. |
| Real provider metadata | Streaming is browsing-only local sample data; AniList remains disabled. | Network allowlist must not change without the owner; no provider API or stream extraction. |
| Additional sources for Manga/Novel | S16 tabs share the same local empty shelf. | Same installation guardrails as streaming sources. |

## A5 boundaries that must not regress

- MOVEXA is fully free: no token, Premium, subscription, ad, invite, daily reward, redeem or
  token-priced unlock.
- All 143 companions are free; Osage-chan is default; companion packages stay byte-identical.
- Dock is Home, My List, Sources, Profile plus the round switcher.
- Sources is empty by design; it must not quietly gain installers or network calls.
- Streaming services are Movies & Series only, browsing-only, with the same Home position and
  “Browsing only. Titles still play through your own source”.
- Provider catalogues show SAMPLE only in debug/profile builds.
- Batch B starts only on a new instruction.
