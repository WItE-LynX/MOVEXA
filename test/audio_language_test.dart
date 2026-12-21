import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/downloads/download_playback.dart';
import 'package:movexa/features/downloads/download_service.dart';
import 'package:movexa/features/player/audio_language.dart';
import 'package:movexa/features/player/local_video_player_screen.dart';
import 'package:movexa/features/player/player_lock_button.dart';
import 'package:movexa/features/player/player_settings.dart';

import 'test_harness.dart';

class _RouteCatcher extends NavigatorObserver {
  final List<Route<dynamic>> pushed = <Route<dynamic>>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushed.add(route);
    super.didPush(route, previousRoute);
  }
}

void main() {
  group('audio language preference', () {
    test('manual pick wins, then download language, then player default',
        () {
      expect(
        resolvePreferredAudio(
          manual: 'Tamil',
          downloaded: 'Hindi',
          playerDefault: 'Japanese',
        ),
        'Tamil',
      );
      expect(
        resolvePreferredAudio(
          downloaded: 'Hindi',
          playerDefault: 'Japanese',
        ),
        'Hindi',
      );
      expect(
        resolvePreferredAudio(playerDefault: 'Japanese'),
        'Japanese',
      );
      expect(resolvePreferredAudio(), 'Auto');
    });

    test('blank values are skipped and Auto is returned when none apply', () {
      expect(
        resolvePreferredAudio(
          manual: '   ',
          downloaded: '',
          playerDefault: ' Japanese ',
        ),
        'Japanese',
      );
      expect(
        resolvePreferredAudio(manual: '', downloaded: '  '),
        'Auto',
      );
      expect(
        resolvePreferredAudio(manual: 'Auto', downloaded: 'Hindi'),
        'Auto',
      );
    });
  });

  group('audio language parsing', () {
    test('recognises full names, dub labels and ISO codes', () {
      expect(audioLanguageNames('Hindi'), <String>{'hindi'});
      expect(audioLanguageNames('Hindi Dub'), <String>{'hindi'});
      expect(audioLanguageNames('hi'), <String>{'hindi'});
      expect(audioLanguageNames('hin'), <String>{'hindi'});
      expect(audioLanguageNames('Cantonese'), <String>{'cantonese'});
      expect(audioLanguageNames('Tamil Audio'), <String>{'tamil'});
    });

    test('format words carry no language', () {
      expect(audioLanguageNames('Original'), isEmpty);
      expect(audioLanguageNames('Auto'), isEmpty);
      expect(audioLanguageNames('Dub'), isEmpty);
      expect(audioLanguageNames(''), isEmpty);
      expect(audioLanguageNames(null), isEmpty);
    });

    test('ISO codes understood by libmpv', () {
      expect(audioIsoCode('Hindi'), 'hin');
      expect(audioIsoCode('Hindi Dub'), 'hin');
      expect(audioIsoCode('hi'), 'hin');
      expect(audioIsoCode('hin'), 'hin');
      expect(audioIsoCode('Cantonese'), 'yue');
      expect(audioIsoCode('Japanese'), 'jpn');
      expect(audioIsoCode('Original'), isNull);
      expect(audioIsoCode('Auto'), isNull);
      expect(audioIsoCode(null), isNull);
    });

    test('track labels prefer title, then language, then numbered fallback',
        () {
      expect(
        audioTrackLabel(const AudioTrack('1', 'Hindi 5.1', 'hin'), index: 0),
        'Hindi 5.1',
      );
      expect(
        audioTrackLabel(const AudioTrack('2', '  ', 'Tamil'), index: 1),
        'Tamil',
      );
      expect(
        audioTrackLabel(const AudioTrack('3', null, null), index: 2),
        'Audio 3',
      );
      expect(
        audioTrackLabel(const AudioTrack('4', null, null)),
        'Audio track',
      );
    });
  });

  group('embedded audio track picker', () {
    const AudioTrack autoTrack = AudioTrack('auto', null, null);
    const AudioTrack noTrack = AudioTrack('no', null, null);
    const AudioTrack japanese =
        AudioTrack('1', 'Japanese', 'jpn');
    const AudioTrack hindi = AudioTrack('2', 'Hindi', 'hin');
    const AudioTrack tamil = AudioTrack('3', null, 'ta');
    const AudioTrack englishDub = AudioTrack('4', 'English Dub', 'eng');

    test('ignores mpv auto/no pseudo tracks', () {
      expect(
        pickAudioTrack(
          const <AudioTrack>[autoTrack, noTrack],
          'Hindi',
        ),
        isNull,
      );
    });

    test('selects the track that matches the preferred language', () {
      expect(
        pickAudioTrack(
          const <AudioTrack>[autoTrack, japanese, englishDub, hindi],
          'Hindi',
        )?.id,
        '2',
      );
      // Match by ISO code even when the title is absent.
      expect(
        pickAudioTrack(
          const <AudioTrack>[japanese, tamil],
          'Tamil',
        )?.id,
        '3',
      );
      // Match a title label such as `English Dub`.
      expect(
        pickAudioTrack(
          const <AudioTrack>[japanese, englishDub],
          'English',
        )?.id,
        '4',
      );
      // A download saved as `Hindi` matches the container's `hin` track.
      expect(
        pickAudioTrack(
          const <AudioTrack>[japanese, englishDub, hindi],
          'Hindi',
        )?.id,
        '2',
      );
    });

    test('returns null when no preference or no matching track exists', () {
      expect(
        pickAudioTrack(const <AudioTrack>[japanese, hindi], 'Auto'),
        isNull,
      );
      expect(
        pickAudioTrack(const <AudioTrack>[japanese, hindi], 'Original'),
        isNull,
      );
      expect(
        pickAudioTrack(const <AudioTrack>[japanese, hindi], null),
        isNull,
      );
      expect(
        pickAudioTrack(const <AudioTrack>[japanese, hindi], 'French'),
        isNull,
      );
    });

    test('keeps the first track when two tracks tie', () {
      const AudioTrack first = AudioTrack('1', 'Hindi', 'hin');
      const AudioTrack second = AudioTrack('2', 'Hindi Dub', 'hin');
      expect(
        pickAudioTrack(const <AudioTrack>[first, second], 'Hindi')?.id,
        '1',
      );
    });
  });

  group('player lock control', () {
    test('lock preference is on by default and persists when disabled',
        () async {
      final AppSettingsController settings = await testSettings();
      expect(PlayerSettings.lockControls(settings), isTrue);
      settings.setPrefBool('player.lock', false);
      expect(PlayerSettings.lockControls(settings), isFalse);
      settings.setPrefBool('player.lock', true);
      expect(PlayerSettings.lockControls(settings), isTrue);
    });

    testWidgets('lock overlay sits at the left-middle edge and fires onLock',
        (WidgetTester tester) async {
      int taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                const ColoredBox(color: Colors.black),
                PlayerLockOverlay(onLock: () => taps++),
              ],
            ),
          ),
        ),
      );
      final Finder lock = find.byKey(const ValueKey<String>('player-lock'));
      expect(lock, findsOneWidget);
      final Size screen = tester.getSize(find.byType(Scaffold));
      final Offset center = tester.getCenter(lock);
      // Left edge, vertically centred: not competing with the top bar.
      expect(center.dx, lessThan(screen.width * 0.2));
      expect((center.dy - screen.height / 2).abs(), lessThan(2));
      expect(find.byIcon(Icons.lock_open_rounded), findsOneWidget);

      await tester.tap(lock);
      expect(taps, 1);
    });

    testWidgets('no lock button appears while the player has no source',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          const LocalVideoPlayerScreen(preferredAudioLanguage: 'Hindi'),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No video source'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('player-lock')),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('download playback language', () {
    testWidgets('openDownloadedEpisode forwards the download language',
        (WidgetTester tester) async {
      final _RouteCatcher catcher = _RouteCatcher();
      late BuildContext pageContext;
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: <NavigatorObserver>[catcher],
          home: Builder(
            builder: (BuildContext context) {
              pageContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final DownloadTask task = DownloadTask(
        id: 'download-1',
        name: 'Downloaded Movie',
        url: 'https://example.com/movie.mp4',
        provider: 'MovieBox',
        status: DownloadStatus.completed,
        filePath: r'C:\Users\test\Downloads\Downloaded Movie.mp4',
        language: 'Hindi',
      );
      unawaited(
        openDownloadedEpisode(pageContext, task, title: 'Downloaded Movie'),
      );
      // Navigator.push and its observer callback run synchronously, so the
      // pushed screen widget can be inspected without mounting the player.
      final MaterialPageRoute<dynamic> route = catcher.pushed
          .whereType<MaterialPageRoute<dynamic>>()
          .where((MaterialPageRoute<dynamic> route) =>
              route.settings.name == 's31Player')
          .single;
      final LocalVideoPlayerScreen screen =
          route.builder(pageContext) as LocalVideoPlayerScreen;
      expect(route.settings.name, 's31Player');
      expect(screen.title, 'Downloaded Movie');
      expect(screen.filePath, task.filePath);
      expect(screen.preferredAudioLanguage, 'Hindi');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('openDownloadedEpisode leaves the language unset when absent',
        (WidgetTester tester) async {
      final _RouteCatcher catcher = _RouteCatcher();
      late BuildContext pageContext;
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: <NavigatorObserver>[catcher],
          home: Builder(
            builder: (BuildContext context) {
              pageContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final DownloadTask task = DownloadTask(
        id: 'download-2',
        name: 'Downloaded Episode',
        url: 'https://example.com/episode.mp4',
        provider: 'MovieBox',
        status: DownloadStatus.completed,
        filePath: r'C:\Users\test\Downloads\Downloaded Episode.mp4',
      );
      unawaited(openDownloadedEpisode(pageContext, task));
      final MaterialPageRoute<dynamic> route = catcher.pushed
          .whereType<MaterialPageRoute<dynamic>>()
          .where((MaterialPageRoute<dynamic> route) =>
              route.settings.name == 's31Player')
          .single;
      final LocalVideoPlayerScreen screen =
          route.builder(pageContext) as LocalVideoPlayerScreen;
      expect(screen.preferredAudioLanguage, isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
