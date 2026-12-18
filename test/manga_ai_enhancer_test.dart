import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/reader/manga_ai_enhancer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled XLSR model asset is present', () async {
    final ByteData data = await rootBundle.load(MangaAiEnhancer.modelAsset);
    expect(data.lengthInBytes, 118324);
  });

  test('enhancer cache key is stable and URL specific', () {
    expect(
      MangaAiEnhancer.cacheKeyFor('https://example.test/ch1/1.jpg'),
      MangaAiEnhancer.cacheKeyFor('https://example.test/ch1/1.jpg'),
    );
    expect(
      MangaAiEnhancer.cacheKeyFor('https://example.test/ch1/1.jpg'),
      isNot(MangaAiEnhancer.cacheKeyFor('https://example.test/ch1/2.jpg')),
    );
  });

  test('enhancer falls back to null without the Android bridge', () async {
    expect(
      await MangaAiEnhancer.enhancePage(
        url: 'https://example.invalid/page.jpg',
      ),
      isNull,
    );
    MangaAiEnhancer.resetForTest();
  });
}
