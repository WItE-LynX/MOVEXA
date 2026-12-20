import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/features/player/downloaded_subtitle_store.dart';

void main() {
  late Directory temp;
  late DownloadedSubtitleStore store;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('movexa-subtitles');
    store = DownloadedSubtitleStore(directoryFactory: () async => temp);
  });

  tearDown(() {
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });

  test('saves, lists and reads a subtitle for one content key', () async {
    final StoredSubtitle? saved = await store.save(
      contentKey: 'mob psycho 100|3',
      label: 'English · Mob.Psycho.S03E01.srt',
      language: 'en',
      text: '1\n00:00:01,000 --> 00:00:03,000\nHello\n',
    );

    expect(saved, isNotNull);
    expect(saved!.contentKey, 'mob psycho 100|3');

    final List<StoredSubtitle> listed = await store.list('mob psycho 100|3');
    expect(listed, hasLength(1));
    expect(listed.single.label, contains('English'));
    expect(await store.read(listed.single), contains('Hello'));

    expect(await store.list('mob psycho 100|1'), isEmpty);
  });

  test('deleting removes both the index entry and the file', () async {
    final StoredSubtitle saved = (await store.save(
      contentKey: 'avatar|1',
      label: 'English',
      text: '1\n00:00:01,000 --> 00:00:02,000\nHi\n',
    ))!;

    await store.delete(saved);

    expect(await store.list('avatar|1'), isEmpty);
    expect(await store.read(saved), isNull);
  });

  test('newest download is listed first', () async {
    await store.save(
      contentKey: 'show|1',
      label: 'First',
      text: '1\n00:00:01,000 --> 00:00:02,000\nA\n',
    );
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await store.save(
      contentKey: 'show|1',
      label: 'Second',
      text: '1\n00:00:03,000 --> 00:00:04,000\nB\n',
    );

    final List<StoredSubtitle> listed = await store.list('show|1');
    expect(listed.map((StoredSubtitle entry) => entry.label),
        <String>['Second', 'First']);
  });

  test('corrupt index is treated as empty instead of throwing', () async {
    File('${temp.path}${Platform.pathSeparator}index.json')
        .writeAsStringSync('not json');
    expect(await store.list('anything|0'), isEmpty);
  });

  test('the same origin is stored once per content key', () async {
    final StoredSubtitle first = (await store.save(
      contentKey: 'show|2',
      label: 'Provider · English',
      text: '1\n00:00:01,000 --> 00:00:02,000\nA\n',
      dedupeKey: 'provider:english',
      source: 'provider',
    ))!;
    final StoredSubtitle second = (await store.save(
      contentKey: 'show|2',
      label: 'Provider · English',
      text: '1\n00:00:01,000 --> 00:00:02,000\nA\n',
      dedupeKey: 'provider:english',
      source: 'provider',
    ))!;

    expect(second.id, first.id);
    expect(await store.list('show|2'), hasLength(1));
    expect(second.source, 'provider');
  });
}
