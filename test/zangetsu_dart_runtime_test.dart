import 'package:flutter_test/flutter_test.dart';
import 'package:zangetsu_source_bridge/zangetsu_source_bridge.dart';

const String _unpackProbeSource = r'''
import 'package:mangayomi/bridge_lib.dart';

class UnpackProbe extends MProvider {
  UnpackProbe({required this.source});

  MSource source;

  @override
  Future<MPages> getPopular(int page) async {
    String packed = "(function(p,a,c,k,e,d){return p;}('3 0=4;',5,5,'alpha|beta|gamma|var|delta'.split('|'),0,{}))";
    // 3 -> dict[3] = var, 0 -> alpha, 4 -> delta.
    String unpacked = unpackJs(packed);
    String untouched = unpackJs("plain source");
    MManga first = MManga();
    first.name = unpacked;
    MManga second = MManga();
    second.name = untouched;
    List<MManga> list = [];
    list.add(first);
    list.add(second);
    return MPages(list, false);
  }
}

UnpackProbe main(MSource source) {
  return UnpackProbe(source: source);
}
''';

void main() {
  test('Dart runtime exposes unpackJs for packed extension scripts', () async {
    final DartSourceRuntime runtime = DartSourceRuntime(
      MSource(id: 1, name: 'Unpack Probe', baseUrl: 'https://example.invalid'),
      _unpackProbeSource,
    );
    addTearDown(runtime.dispose);
    final MPages pages = await runtime.getPopular(1);
    expect(pages.list.map((MManga manga) => manga.name).toList(), [
      'var alpha=delta;',
      'plain source',
    ]);
  });
}
