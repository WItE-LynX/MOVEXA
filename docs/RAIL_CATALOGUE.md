# Phase 4 rail catalogue (CR-04)

Every Home rail is local mock content. No rail calls a network service, and no
third-party title or artwork is bundled. The catalogue lives in
`lib/core/content/rail_catalogue.dart`; `MockHomeRepository` fills each rail
from `MockCatalogue.forType`.

## Rules

- 13 rails per content type (CR-04 asks for at least 12).
- The id is the persistence key (`home_rows_prefs.<type>.order` and `.hidden`),
  so ids must stay stable.
- Order and visibility are stored per content type. Changing Anime never
  reshuffles Movies & Series.
- The hero carousel is always first and cannot be hidden.
- At least one rail must stay visible.
- Phase 3's single five-row order migrates into Movies & Series only. Anime,
  Manga and Novels start from the Phase 4 defaults.
- "Continue" uses the reading verb for Manga and Novels. The reading-verb
  wording itself is still Q-102.

## Movies & Series (`movieTv`)

| # | id | Title | Filled with |
|---|---|---|---|
| 1 | `continue` | Continue Watching | progress items |
| 2 | `recent` | Recently Added | local catalogue cycle |
| 3 | `trending` | Trending Now | local catalogue cycle |
| 4 | `popular` | Popular This Week | local catalogue cycle |
| 5 | `topRated` | Top Rated | rating sort |
| 6 | `newReleases` | New Releases | local catalogue cycle |
| 7 | `because` | Because You Watched | local history placeholder |
| 8 | `acclaimed` | Critically Acclaimed | local catalogue cycle |
| 9 | `action` | Action & Adventure | local catalogue cycle |
| 10 | `scifi` | Sci-Fi & Fantasy | local catalogue cycle |
| 11 | `gems` | Hidden Gems | local catalogue cycle |
| 12 | `rewatch` | Watch It Again | local catalogue cycle |
| 13 | `coming` | Coming Soon | local catalogue cycle |

## Anime (`anime`)

| # | id | Title |
|---|---|---|
| 1 | `continue` | Continue Watching |
| 2 | `newEpisodes` | New Episodes |
| 3 | `trending` | Trending Anime |
| 4 | `seasonal` | Popular This Season |
| 5 | `topRated` | Top Rated |
| 6 | `simulcast` | Simulcasts |
| 7 | `dubbed` | Dubs & Subs |
| 8 | `studio` | Studio Spotlight |
| 9 | `isekai` | Isekai & Fantasy |
| 10 | `slice` | Slice of Life |
| 11 | `animeMovies` | Anime Movies |
| 12 | `classics` | Classic Series |
| 13 | `shorts` | Short Episodes |

## Manga (`manga`)

| # | id | Title |
|---|---|---|
| 1 | `continue` | Continue Reading |
| 2 | `newChapters` | New Chapters |
| 3 | `trending` | Trending Manga |
| 4 | `popular` | Popular This Week |
| 5 | `topRated` | Top Rated |
| 6 | `newReleases` | New Releases |
| 7 | `shonen` | Weekly Shonen |
| 8 | `shojo` | Shojo & Josei |
| 9 | `seinen` | Seinen |
| 10 | `oneShots` | One-Shots |
| 11 | `completed` | Completed Series |
| 12 | `digital` | Digital First |
| 13 | `staffPicks` | Staff Picks |

## Novels (`novel`)

| # | id | Title |
|---|---|---|
| 1 | `continue` | Continue Reading |
| 2 | `newChapters` | New Chapters |
| 3 | `trending` | Trending Novels |
| 4 | `popular` | Popular This Week |
| 5 | `topRated` | Top Rated |
| 6 | `newReleases` | New Releases |
| 7 | `fantasy` | Fantasy |
| 8 | `romance` | Romance |
| 9 | `mystery` | Mystery & Thriller |
| 10 | `scifi` | Sci-Fi |
| 11 | `shortReads` | Short Reads |
| 12 | `completed` | Completed |
| 13 | `award` | Award Winners |

## Customise Home

Settings > Appearance & navigation > Customise Home lists every rail in the
selected catalogue with:

- a content-type selector (editor-only; it does not change the app's active
  type);
- up/down reorder buttons;
- a show/hide switch that refuses to hide the last visible rail;
- Reset, which restores that type's default order and visibility only.

The same screen is the one reachable from Settings, not a second editor.
