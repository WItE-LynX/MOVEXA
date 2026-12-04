# Archived features

## Streaming services (archived 4 December 2026, CR-56)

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
