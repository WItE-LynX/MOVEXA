# Archived features

## Tokens and Premium (archived 6 December 2026, CR-71)

**App archive tag:** `archive-tokens-premium-2026-12-06`; branch
`archive-tokens-premium-2026-12-06` points at the same commit.
**Related-file zip:** `D:\MOVEXA_BACKUPS\archive_tokens_premium\tokens_premium_2026-12-06.zip`
**SHA-256:** `163FE4FE8E5C0491A528DD694F16E32AD773E479B0D0744FF15A2106F39FD4D6`
**Entries:** 172 (150 files plus directory records), including the whole `SPEC_V2` tree.

The zip holds `lib/core/tokens/token_service.dart`,
`lib/features/premium/tokens_premium_screen.dart`, the token/Premium branches of the
dock, Profile, Settings, onboarding, companion library and Senpai screens, the token
tests, and the related docs/specs (`SPEC_V2/10_TOKEN_PREMIUM_SPEC.md`,
`SPEC_V2/02_SCREEN_SPECS/S74_Tokens_and_Premium.md`, `SPEC_V2/00_DECISIONS_LOCKED.md`,
`SPEC_V2/12_CHANGE_REQUESTS.md`). Shared files continue to exist without their
token/Premium branches and are fully preserved by the tag/branch.

### Restore

1. Inspect without changing the working tree:
   `git show archive-tokens-premium-2026-12-06 --stat`
   or switch a scratch branch:
   `git switch -c restore-tokens archive-tokens-premium-2026-12-06`.
2. Restore the removed source and the shared files whose token branches are needed:
   `git checkout archive-tokens-premium-2026-12-06 -- lib/core/tokens/token_service.dart lib/features/premium/tokens_premium_screen.dart lib/core/ui/shell_dock.dart lib/core/navigation/root_shell.dart lib/core/navigation/app_route.dart lib/core/navigation/app_navigator.dart lib/core/settings/app_settings.dart lib/features/profiles/profile_home_screen.dart lib/features/settings/settings_screen.dart lib/features/startup/onboarding_screen.dart lib/features/companions/data/companion_library.dart lib/features/companions/data/companion_seed.dart lib/features/senpai/senpai_screen.dart test/`
3. Restore the related tests and any remaining shared branches from the same tag.
   Do not hand-merge the companion seed: restore it whole or regenerate it from the
   archived generator so the 143 companion packages stay byte-identical.
4. If the tag is unavailable, unzip the related-file zip over `D:\MOVEXA`; it preserves
   the `app/...` and `SPEC_V2/...` paths.
5. The token keys dropped by the A5 migration are local-only and are not restored by the
   archive. Backups made before A5 still restore because the settings loader ignores
   unknown keys; a restored build starts with a zero balance.
6. Run `flutter analyze` and `flutter test` before shipping.

### Why it was archived

CR-71 makes MOVEXA fully free. Tokens, Premium, subscriptions, paid gates, rewarded ads,
invites, daily rewards, redemption and token-priced unlocks are removed from the product,
strings, tests and assets. The code and specs are archived rather than deleted. The archive
supersedes D-TOK-57's Tokens dock tab; the dock is now Home, My List, Sources, Profile.

## Streaming services (archived 4 December 2026, CR-56; restored 6 December 2026, CR-72)

> **Restored:** CR-72 (user override of CR-56) restores this feature from this archive,
> byte-identical to the 4 December tree. See `docs/BATCH_A5_REPORT.md`. The archive stays
> in place for rollback.

**App archive commit:** `batch-a4-start`-era tree tagged
`archive-streaming-services-2026-12-04`; branch
`archive-streaming-services-2026-12-04` points at the same commit.
**Related-file zip:** `D:\MOVEXA_BACKUPS\archive_streaming_services\streaming_services_2026-12-04.zip`
**SHA-256:** `1BC5E1E1C7B99ED06631C226B7DC2DD42E5ED73E6D6401D2E935258A0868EA9A`
**Zip size:** 1,273,374 B.

The zip holds the removed source, tests, generator tool, bundled logo assets, the `tmdb.png`
provider mark and the related docs/specs: `ASSET_INDEX.md`, `BATCH_A2_LOGO_MAP.md`,
`S15_Providers_hub.md`, `S52_Streaming_services.md`, `S91_Streaming_provider.md`. Shared files
that lost streaming branches are fully preserved by the archive tag/branch.

### Restore

1. Inspect without changing the working tree:
   `git show archive-streaming-services-2026-12-04 --stat`
   or switch a scratch branch:
   `git switch -c restore-streaming archive-streaming-services-2026-12-04`.
2. For a related-file restore on the current branch:
   `git checkout archive-streaming-services-2026-12-04 -- lib/features/settings/streaming_provider_screen.dart lib/features/settings/streaming_services_screen.dart lib/features/home/widgets/streaming_row.dart lib/features/home/widgets/streaming_banner.dart lib/features/catalogue/data/mock_providers.dart lib/features/catalogue/data/provider_seed.dart lib/core/ui/provider_tile.dart assets/streaming_logos test/batch_a2_m5_test.dart test/batch_a2_m8_test.dart`
3. Restore the shared branches that were removed (Home row, routes, filters, Customise Home,
   settings, strings, tests) from the same tag, or cherry-pick the inverse of the removal commit.
4. Unzip the related-file zip over `D:\MOVEXA` if the tag is unavailable; it preserves the
   `app/...` and `SPEC_V2/...` paths.
5. Re-run `dart run tools/build_provider_seed.dart` (or the archived generator noted in the files)
   if the provider seed is restored, then `flutter analyze` and `flutter test`.
6. The user's original logo files in `D:\MOVEXA\user_assets\streaming_logos` were never touched;
   do not delete them.

### Why it was archived

CR-56 removes streaming services from the product because of copyright risk. The code, data,
bundled logos and specs are archived rather than deleted, and the user's originals stay in place.
