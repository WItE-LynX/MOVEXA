import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/downloads/download_service.dart';
import 'package:movexa/features/library/downloads_screen.dart';

import 'test_harness.dart';

Map<String, Object?> _completedTask({
  required String id,
  required String episode,
  int bytes = 5 * 1024 * 1024,
  int minute = 0,
}) {
  final DateTime created = DateTime(2026, 12, 11, 12, minute);
  return <String, Object?>{
    'id': id,
    'name': 'Test Show · $episode',
    'url': 'https://example.com/$id.m4s',
    'provider': 'TestSource',
    'quality': '1080p',
    'headers': const <String, String>{},
    'isHls': false,
    'isDash': true,
    'isDashDownload': true,
    'contentType': 'anime',
    'titleName': 'Test Show',
    'episodeLabel': episode,
    'posterUrl': null,
    'episodePosterUrl': null,
    'language': 'Hindi',
    'status': 'completed',
    'receivedBytes': bytes,
    'downloadedBytes': bytes,
    'startedAt': created.toIso8601String(),
    'totalBytes': bytes,
    'filePath': null,
    'error': null,
    'createdAt': created.toIso8601String(),
  };
}

void main() {
  testWidgets('folder tile and poster open the hero folder page',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final String tasks = jsonEncode(<Map<String, Object?>>[
      _completedTask(id: 'ep-1', episode: 'Episode 1', minute: 0),
      _completedTask(id: 'ep-2', episode: 'Episode 2', minute: 1),
    ]);
    final AppSettingsController settings = await testSettings(
      <String, Object>{'downloads.tasks.v1': tasks},
    );
    DownloadService.instance.debugReset();
    addTearDown(DownloadService.instance.debugReset);
    // Loading touches the path-provider channel for orphan cleanup, which only
    // completes under real async; the fake-async widget zone would hang.
    await tester.runAsync(() => DownloadService.instance.load());
    expect(DownloadService.instance.tasks, hasLength(2));

    await tester.pumpWidget(testApp(const DownloadsScreen(), settings));
    await tester.pumpAndSettle();

    expect(find.text('Test Show'), findsOneWidget);
    expect(find.text('Episode 1'), findsNothing,
        reason: 'episodes live inside the folder, not on the list');
    expect(
      find.byKey(const ValueKey<String>('download-folder-anime-Test Show')),
      findsOneWidget,
    );

    // The title/folder row enters the folder.
    await tester.tap(
      find.byKey(const ValueKey<String>('download-folder-anime-Test Show')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('download-folder-screen')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('download-folder-hero')),
      findsOneWidget,
    );
    expect(find.text('Episode 1'), findsOneWidget);
    expect(find.text('Episode 2'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('download-folder-back')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('downloads-screen')),
      findsOneWidget,
    );

    // The poster is the same folder target.
    await tester.tap(
      find.byKey(
        const ValueKey<String>('download-folder-poster-anime-Test Show'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('download-folder-screen')),
      findsOneWidget,
    );
  });

  testWidgets('batch hold starts and stops the foreground service',
      (WidgetTester tester) async {
    final List<MethodCall> calls = <MethodCall>[];
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.lynxd.movexa/downloads'),
      (MethodCall call) async {
        calls.add(call);
        return true;
      },
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        const MethodChannel('com.lynxd.movexa/downloads'),
        null,
      ),
    );
    DownloadService.instance.debugReset();
    addTearDown(DownloadService.instance.debugReset);

    // The download sheet holds the service while it resolves the batch, before
    // the first task exists.
    DownloadService.instance.beginBackgroundHold();
    await tester.pump();
    expect(calls.map((MethodCall call) => call.method), <String>['start']);
    expect(
      (calls.single.arguments as Map<Object?, Object?>)['text'],
      'Preparing downloads',
    );

    // Releasing the empty batch stops the notification again.
    DownloadService.instance.endBackgroundHold();
    await tester.pump();
    expect(calls.last.method, 'stop');
  });
}
