import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/content/content_type.dart';
import 'package:movexa/features/home/models/home_models.dart';
import 'package:movexa/features/metadata/data/anilist_models.dart';
import 'package:movexa/features/metadata/data/metadata_mapping.dart';
import 'package:movexa/features/sources/source_auto_resolve.dart';
import 'package:movexa/features/sources/source_language_index.dart';
import 'package:movexa/features/sources/source_models.dart';

import 'test_harness.dart';

void main() {
  test('an AniList synonym is a search hint, never exact audio proof',
      () async {
    // AniList really lists "Black Clover" as a synonym of the Petit Clover
    // Advance spin-off. That parent-work row must not paint this poster HINDI.
    const AniListMedia media = AniListMedia(
      id: 155017,
      title: AniListTitleNames(romaji: 'Petit Clover Advance'),
      type: 'ANIME',
      format: 'TV',
      seasonYear: 2023,
      synonyms: <String>['Black Clover'],
    );
    final MediaTitle title = mapAniListMedia(
      media,
      contentType: ContentType.anime,
    );

    expect(title.alternativeTitles, isNot(contains('Black Clover')));
    expect(title.searchAliases, contains('Black Clover'));

    final SourceResolveRequest request = SourceResolveRequest(
      title: title.title,
      kind: SourceKind.streaming,
      alternativeTitles: title.alternativeTitles,
      searchAliases: title.searchAliases,
      year: title.year,
    );
    // The synonym is worth searching...
    expect(request.queries, contains('Black Clover'));
    // ...but it cannot make a "Black Clover [Hindi]" row an exact match.
    expect(request.titleKeys, isNot(contains('blackclover')));

    final SourceLanguageIndex index = SourceLanguageIndex(await testSettings());
    index.recordAll(<SourceIndexEntry>[
      SourceIndexEntry(
        name: 'Black Clover [Hindi]',
        languages: <String>{'hindi'},
        source: 'MovieBox',
        evidence: 'test',
        observedAt: DateTime(2026, 12, 12),
        kind: 'series',
      ),
    ]);
    expect(index.languagesFor(title, ContentType.anime), isEmpty);
  });
}
