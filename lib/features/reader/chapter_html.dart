/// Converts chapter HTML returned by LNReader/Mangayomi novel sources into
/// plain paragraphs the reader can lay out.
///
/// Sources return wildly different markup (full `<html>` documents, `<p>`
/// blocks, `<br>`-separated text, entity-encoded prose). This helper is
/// intentionally tolerant: it drops scripts/styles, treats block tags and
/// `<br>` as paragraph breaks, strips the remaining tags, decodes common named
/// and numeric entities and collapses whitespace inside each paragraph.
List<String> htmlToChapterParagraphs(String html) {
  if (html.trim().isEmpty) return const <String>[];
  const String hardBreak = '\u0000';
  String text = html.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  text = text.replaceAll(RegExp(r'<!--[\s\S]*?-->'), ' ');
  text = text.replaceAll(
    RegExp(
      r'<(script|style|noscript|svg|head|template)\b[^>]*>[\s\S]*?</\1\s*>',
      caseSensitive: false,
    ),
    hardBreak,
  );
  text = text.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), hardBreak);
  text = text.replaceAll(
    RegExp(
      r'</?(?:p|div|section|article|h[1-6]|li|ul|ol|dl|dt|dd|tr|td|th|'
      r'table|blockquote|pre|hr|header|footer|aside|figure|figcaption|main)\b'
      r'[^>]*>',
      caseSensitive: false,
    ),
    hardBreak,
  );
  text = text.replaceAll(RegExp(r'</?[A-Za-z][^>]*>'), ' ');
  text = _decodeEntities(text);
  final List<String> paragraphs = <String>[];
  for (final String chunk in text.split(hardBreak)) {
    final String normalized =
        chunk.replaceAll(RegExp(r'[\s\u00A0\u200B\uFEFF]+'), ' ').trim();
    if (normalized.isNotEmpty) paragraphs.add(normalized);
  }
  return paragraphs;
}

const Map<String, String> _namedEntities = <String, String>{
  'nbsp': ' ',
  'ensp': ' ',
  'emsp': ' ',
  'thinsp': ' ',
  'amp': '&',
  'lt': '<',
  'gt': '>',
  'quot': '"',
  'apos': "'",
  'ldquo': '\u201C',
  'rdquo': '\u201D',
  'lsquo': '\u2018',
  'rsquo': '\u2019',
  'sbquo': '\u201A',
  'bdquo': '\u201E',
  'mdash': '\u2014',
  'ndash': '\u2013',
  'hellip': '\u2026',
  'middot': '\u00B7',
  'bull': '\u2022',
  'copy': '\u00A9',
  'reg': '\u00AE',
  'trade': '\u2122',
  'laquo': '\u00AB',
  'raquo': '\u00BB',
  'times': '\u00D7',
  'divide': '\u00F7',
  'deg': '\u00B0',
  'plusmn': '\u00B1',
  'frac12': '\u00BD',
  'frac14': '\u00BC',
  'frac34': '\u00BE',
  'sect': '\u00A7',
  'para': '\u00B6',
  'eacute': '\u00E9',
  'egrave': '\u00E8',
  'aacute': '\u00E1',
  'agrave': '\u00E0',
  'iacute': '\u00ED',
  'oacute': '\u00F3',
  'uacute': '\u00FA',
  'ntilde': '\u00F1',
  'ccedil': '\u00E7',
  'uuml': '\u00FC',
  'ouml': '\u00F6',
  'auml': '\u00E4',
  'szlig': '\u00DF',
};

final RegExp _entityPattern =
    RegExp(r'&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z][a-zA-Z0-9]+);');

String _decodeEntities(String input) {
  return input.replaceAllMapped(_entityPattern, (Match match) {
    final String token = match.group(1)!;
    if (token.startsWith('#x') || token.startsWith('#X')) {
      final int? code = int.tryParse(token.substring(2), radix: 16);
      return _fromCodePoint(code) ?? match.group(0)!;
    }
    if (token.startsWith('#')) {
      final int? code = int.tryParse(token.substring(1));
      return _fromCodePoint(code) ?? match.group(0)!;
    }
    return _namedEntities[token.toLowerCase()] ?? match.group(0)!;
  });
}

String? _fromCodePoint(int? code) {
  if (code == null || code <= 0 || code > 0x10FFFF) return null;
  if (code >= 0xD800 && code <= 0xDFFF) return null;
  try {
    return String.fromCharCode(code);
  } catch (_) {
    return null;
  }
}
