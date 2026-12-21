import 'package:flutter_test/flutter_test.dart';
import 'package:zangetsu_source_bridge/zangetsu_source_bridge.dart';

const String _mangaHereLikeHtml = '''
<!DOCTYPE html>
<html>
<body>
  <div class="detail">
    <p class="detail-info-right-say"><a href="/author/kamuro/">KAMURO Koreaki</a></p>
    <p class="fullcontent">A short description.</p>
    <p class="detail-info-right-title-tip">Completed</p>
    <div class="detail-info-right-tag-list">
      <a href="/tag/action/">Action</a>
      <a href="/tag/comedy/">Comedy</a>
      <a href="/tag/drama/">Drama</a>
    </div>
    <ul class="detail-main-list">
      <li><a href="/manga/sample/v01/c002/1.html"><p class="title3">Vol.01 Ch.002</p><p class="title2">Jan 01,2026</p></a></li>
      <li><a href="/manga/sample/v01/c001/1.html"><p class="title3">Vol.01 Ch.001</p><p class="title2">Dec 31,2025</p></a></li>
    </ul>
  </div>
  <script type="text/javascript">eval(function(p,a,c,k,e,d){return p;}('x',1,1,'x'.split('|'),0,{}))</script>
</body>
</html>
''';

void main() {
  group('MDocument.xpath', () {
    late MDocument doc;

    setUp(() {
      doc = MDocument.parse(_mangaHereLikeHtml);
    });

    test('returns a single match (author) instead of dropping it', () {
      final List<String> authors = doc.xpath(
        '//*[@class="detail-info-right-say"]/a/text()',
      );
      expect(authors, hasLength(1));
      expect(authors.first, 'KAMURO Koreaki');
    });

    test('returns a single attribute match', () {
      final List<String> hrefs = doc.xpath(
        '//*[@class="detail-info-right-say"]/a/@href',
      );
      expect(hrefs, ['/author/kamuro/']);
    });

    test('returns all matches for multi-result queries', () {
      expect(doc.xpath('//*[@class="detail-info-right-tag-list"]/a/text()'), [
        'Action',
        'Comedy',
        'Drama',
      ]);
      expect(doc.xpath('//*[@class="detail-main-list"]/li/a/@href'), [
        '/manga/sample/v01/c002/1.html',
        '/manga/sample/v01/c001/1.html',
      ]);
    });

    test('supports contains(text(), ...) predicates', () {
      final List<String> scripts = doc.xpath(
        "//script[contains(text(),'function(p,a,c,k,e,d)')]/text()",
      );
      expect(scripts, hasLength(1));
      expect(scripts.first, contains("split('|')"));
    });

    test('returns an empty list when nothing matches', () {
      expect(doc.xpath('//*[@class="does-not-exist"]/a/text()'), isEmpty);
      expect(doc.xpath('//*[@class="detail-info-right-say"]/a/@data-missing'), [
        '',
      ]);
    });

    test('xpathFirst keeps working for single values', () {
      expect(
        doc.xpathFirst('//*[@class="detail-info-right-title-tip"]/text()'),
        'Completed',
      );
    });
  });

  group('MElement.xpath', () {
    test('returns single and multiple matches scoped to the element', () {
      final MDocument doc = MDocument.parse(_mangaHereLikeHtml);
      final MElement? detail = doc.selectFirst('div.detail');
      expect(detail, isNotNull);
      expect(
        detail!.xpath('//*[@class="detail-info-right-say"]/a/text()'),
        ['KAMURO Koreaki'],
      );
      expect(
        detail.xpath('//*[@class="detail-info-right-tag-list"]/a/text()'),
        ['Action', 'Comedy', 'Drama'],
      );
      expect(
        detail.xpath('//*[@class="detail-main-list"]/li/a/p[@class="title3"]/text()'),
        ['Vol.01 Ch.002', 'Vol.01 Ch.001'],
      );
      expect(detail.xpath('//*[@class="missing"]/text()'), isEmpty);
    });
  });
}
