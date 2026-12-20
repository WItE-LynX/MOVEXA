import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/update/update_center.dart';
import 'package:movexa/core/update/update_dialogs.dart';
import 'package:movexa/core/update/update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_harness.dart';

UpdateInfo _info({
  String version = '1.2.0',
  String notes = '# Highlights\n- **Faster** playback\n- Bug fixes',
  bool isPrerelease = false,
}) {
  return UpdateInfo(
    version: version,
    notes: notes,
    apkUrl: 'https://example.com/MOVEXA-v$version.apk',
    assetName: 'MOVEXA-v$version-arm64-v8a.apk',
    apkSize: 2048,
    isPrerelease: isPrerelease,
  );
}

class _FakeUpdateService extends UpdateService {
  _FakeUpdateService({
    this.info,
    this.downloadFile,
    this.downloadFailures = 0,
    this.installOk = true,
  });

  UpdateInfo? info;
  File? downloadFile;
  int downloadFailures;
  bool installOk;
  int checkCalls = 0;
  bool? lastIncludePrerelease;
  int downloadCalls = 0;
  int installCalls = 0;
  File? lastInstalled;

  @override
  Future<UpdateInfo?> checkForUpdate({
    List<String>? abis,
    bool includePrerelease = false,
  }) async {
    checkCalls++;
    lastIncludePrerelease = includePrerelease;
    return info;
  }

  @override
  Future<File> downloadApk(
    String url, {
    int expectedSize = 0,
    String? expectedSha256,
    String fileName = 'movexa-update.apk',
    void Function(double progress)? onProgress,
  }) async {
    downloadCalls++;
    onProgress?.call(0.5);
    if (downloadFailures > 0) {
      downloadFailures--;
      throw Exception('Network down');
    }
    final File file = downloadFile ??
        File(
          '${Directory.systemTemp.path}${Platform.pathSeparator}'
          'movexa_update_test.apk',
        );
    if (!file.existsSync()) {
      file.writeAsBytesSync(<int>[1, 2, 3, 4]);
    }
    onProgress?.call(1);
    return file;
  }

  @override
  Future<bool> installApk(File apk) async {
    installCalls++;
    lastInstalled = apk;
    return installOk;
  }
}

class _UpdateHost extends StatefulWidget {
  const _UpdateHost({required this.settings, required this.service});

  final AppSettingsController settings;
  final UpdateService service;

  @override
  State<_UpdateHost> createState() => _UpdateHostState();
}

class _UpdateHostState extends State<_UpdateHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      UpdateCenter.maybeShowAtStartup(
        context,
        widget.settings,
        service: widget.service,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('host')));
  }
}

Future<ValueNotifier<UpdateDialogChoice?>> _openUpdateDialog(
  WidgetTester tester,
  AppSettingsController settings,
  UpdateAvailableDialog dialog,
) async {
  final ValueNotifier<UpdateDialogChoice?> result =
      ValueNotifier<UpdateDialogChoice?>(null);
  await tester.pumpWidget(
    testApp(
      Builder(
        builder: (BuildContext context) {
          return Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result.value = await showDialog<UpdateDialogChoice>(
                    context: context,
                    builder: (_) => dialog,
                  );
                },
                child: const Text('open'),
              ),
            ),
          );
        },
      ),
      settings,
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return result;
}

void main() {
  setUp(UpdateCenter.resetSessionForTest);
  tearDown(UpdateCenter.resetSessionForTest);

  group('version ordering and beta selection', () {
    test('compareVersions follows semver pre-release ordering', () {
      expect(UpdateService.compareVersions('1.2.0', '1.1.9'), greaterThan(0));
      expect(UpdateService.compareVersions('v1.0.0', '1.0.0'), 0);
      expect(UpdateService.compareVersions('1.0.0', '1.0.0+5'), 0);
      expect(
        UpdateService.compareVersions('1.0.0', '1.0.0-beta1'),
        greaterThan(0),
      );
      expect(
        UpdateService.compareVersions('1.0.0-beta1', '1.0.0'),
        lessThan(0),
      );
      expect(
        UpdateService.compareVersions('1.1.0-beta2', '1.1.0-beta1'),
        greaterThan(0),
      );
      expect(
        UpdateService.compareVersions('1.1.0-beta2', '1.0.0'),
        greaterThan(0),
      );
    });

    test('pickNewestRelease allows pre-releases and skips drafts', () {
      final List<Map<String, Object?>> releases = <Map<String, Object?>>[
        <String, Object?>{
          'tag_name': 'v1.1.0-beta2',
          'body': 'Beta 2',
          'prerelease': true,
          'draft': false,
          'assets': <Map<String, Object?>>[
            <String, Object?>{
              'name': 'MOVEXA-v1.1.0-beta2-arm64-v8a.apk',
              'browser_download_url': 'https://example.com/beta2.apk',
            },
          ],
        },
        <String, Object?>{
          'tag_name': 'v2.0.0',
          'body': 'Draft',
          'prerelease': false,
          'draft': true,
          'assets': <Map<String, Object?>>[
            <String, Object?>{
              'name': 'MOVEXA-v2.0.0-arm64-v8a.apk',
              'browser_download_url': 'https://example.com/draft.apk',
            },
          ],
        },
        <String, Object?>{
          'tag_name': 'v1.1.0-beta1',
          'body': 'Beta 1',
          'prerelease': true,
          'draft': false,
          'assets': <Map<String, Object?>>[
            <String, Object?>{
              'name': 'MOVEXA-v1.1.0-beta1-arm64-v8a.apk',
              'browser_download_url': 'https://example.com/beta1.apk',
            },
          ],
        },
        <String, Object?>{
          'tag_name': 'v1.0.0',
          'body': 'Old',
          'prerelease': false,
          'draft': false,
          'assets': <Map<String, Object?>>[
            <String, Object?>{
              'name': 'MOVEXA-v1.0.0-arm64-v8a.apk',
              'browser_download_url': 'https://example.com/old.apk',
            },
          ],
        },
      ];

      final UpdateInfo? picked = UpdateService.pickNewestRelease(
        releases,
        currentVersion: '1.0.0',
        abis: <String>['arm64-v8a'],
      );
      expect(picked, isNotNull);
      expect(picked!.version, '1.1.0-beta2');
      expect(picked.isPrerelease, isTrue);
      expect(picked.notes, 'Beta 2');

      expect(
        UpdateService.pickNewestRelease(
          releases,
          currentVersion: '2.0.0',
          abis: <String>['arm64-v8a'],
        ),
        isNull,
      );
    });
  });

  group('UpdateAvailableDialog', () {
    testWidgets('shows title, version, accent chip, notes and actions',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await _openUpdateDialog(
        tester,
        settings,
        UpdateAvailableDialog(info: _info(version: '1.3.0', isPrerelease: true)),
      );

      expect(find.text('Update available'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('update-version')), findsOneWidget);
      expect(find.text('Version 1.3.0'), findsOneWidget);
      expect(find.text('Beta'), findsOneWidget);
      expect(find.text("What's new"), findsOneWidget);
      expect(find.text('Highlights'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('update-skip')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('update-later')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('update-now')), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Later'), findsOneWidget);
      expect(find.text('Update'), findsOneWidget);
    });

    testWidgets('empty notes fall back to a short summary',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await _openUpdateDialog(
        tester,
        settings,
        UpdateAvailableDialog(info: _info(notes: '   ')),
      );
      expect(find.text('Bug fixes and improvements.'), findsOneWidget);
    });

    testWidgets('Later pops with later and runs the callback',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      int laterCalls = 0;
      final ValueNotifier<UpdateDialogChoice?> result =
          await _openUpdateDialog(
        tester,
        settings,
        UpdateAvailableDialog(
          info: _info(),
          onLater: () => laterCalls++,
        ),
      );

      await tester.tap(find.byKey(const ValueKey<String>('update-later')));
      await tester.pumpAndSettle();
      expect(laterCalls, 1);
      expect(result.value, UpdateDialogChoice.later);
      expect(find.text('Update available'), findsNothing);
    });

    testWidgets('Skip stores the version permanently in SharedPreferences',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final ValueNotifier<UpdateDialogChoice?> result =
          await _openUpdateDialog(
        tester,
        settings,
        UpdateAvailableDialog(info: _info(version: '1.4.0')),
      );

      await tester.tap(find.byKey(const ValueKey<String>('update-skip')));
      await tester.pumpAndSettle();
      expect(result.value, UpdateDialogChoice.skip);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(updateSkippedVersionKey), '1.4.0');
    });

    testWidgets('Skip callback runs when provided', (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final List<String> skipped = <String>[];
      final ValueNotifier<UpdateDialogChoice?> result =
          await _openUpdateDialog(
        tester,
        settings,
        UpdateAvailableDialog(
          info: _info(version: '1.5.0'),
          onSkip: (String version) async => skipped.add(version),
        ),
      );
      await tester.tap(find.byKey(const ValueKey<String>('update-skip')));
      await tester.pumpAndSettle();
      expect(skipped, <String>['1.5.0']);
      expect(result.value, UpdateDialogChoice.skip);
    });

    testWidgets('Update downloads, installs and then offers Close',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final Directory dir =
          Directory.systemTemp.createTempSync('movexa_update_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final File apk = File('${dir.path}${Platform.pathSeparator}app.apk');
      apk.writeAsBytesSync(<int>[1, 2, 3], flush: true);
      final _FakeUpdateService service = _FakeUpdateService(
        downloadFile: apk,
        installOk: true,
      );
      final ValueNotifier<UpdateDialogChoice?> result =
          await _openUpdateDialog(
        tester,
        settings,
        UpdateAvailableDialog(info: _info(), service: service),
      );

      await tester.tap(find.byKey(const ValueKey<String>('update-now')));
      await tester.pumpAndSettle();

      expect(service.downloadCalls, 1);
      expect(service.installCalls, 1);
      expect(service.lastInstalled?.path, apk.path);
      expect(
        find.textContaining('Installer opened. Follow the system prompt'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('update-now')), findsNothing);
      expect(find.byKey(const ValueKey<String>('update-skip')), findsNothing);
      expect(find.text('Close'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Update available'), findsNothing);
      expect(result.value, isNull);
    });

    testWidgets('install failure shows an error and Retry reuses the download',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final Directory dir =
          Directory.systemTemp.createTempSync('movexa_update_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final File apk = File('${dir.path}${Platform.pathSeparator}app.apk');
      apk.writeAsBytesSync(<int>[1, 2, 3], flush: true);
      final _FakeUpdateService service = _FakeUpdateService(
        downloadFile: apk,
        installOk: false,
      );
      await _openUpdateDialog(
        tester,
        settings,
        UpdateAvailableDialog(info: _info(), service: service),
      );

      await tester.tap(find.byKey(const ValueKey<String>('update-now')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('update-error')), findsOneWidget);
      expect(
        find.textContaining('Allow MOVEXA to install unknown apps'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('update-retry')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('update-skip')), findsOneWidget);

      service.installOk = true;
      await tester.tap(find.byKey(const ValueKey<String>('update-retry')));
      // Let the cached APK's real File.exists() check resolve, then rebuild.
      // Poll in real time so a loaded full-suite run cannot lose the race.
      for (int i = 0; i < 200 && service.installCalls < 2; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(service.downloadCalls, 1);
      expect(service.installCalls, 2);
      expect(
        find.textContaining('Installer opened. Follow the system prompt'),
        findsOneWidget,
      );
    });

    testWidgets('download failure shows the message and Retry downloads again',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final Directory dir =
          Directory.systemTemp.createTempSync('movexa_update_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final File apk = File('${dir.path}${Platform.pathSeparator}app.apk');
      apk.writeAsBytesSync(<int>[1, 2, 3], flush: true);
      final _FakeUpdateService service = _FakeUpdateService(
        downloadFile: apk,
        downloadFailures: 1,
      );
      await _openUpdateDialog(
        tester,
        settings,
        UpdateAvailableDialog(info: _info(), service: service),
      );

      await tester.tap(find.byKey(const ValueKey<String>('update-now')));
      await tester.pumpAndSettle();
      expect(find.text('Network down'), findsOneWidget);
      expect(service.installCalls, 0);

      await tester.tap(find.byKey(const ValueKey<String>('update-retry')));
      await tester.pumpAndSettle();
      expect(service.downloadCalls, 2);
      expect(service.installCalls, 1);
      expect(find.textContaining('Installer opened'), findsOneWidget);
    });
  });

  group('CheckUpdatesDialog', () {
    testWidgets('reports when the app is already up to date',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final _FakeUpdateService service = _FakeUpdateService();
      await tester.pumpWidget(
        testApp(
          Scaffold(body: CheckUpdatesDialog(service: service)),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(service.checkCalls, 1);
      expect(service.lastIncludePrerelease, isFalse);
      expect(find.text('Check for updates'), findsOneWidget);
      expect(find.textContaining('No newer release was found'), findsOneWidget);
      expect(find.text('Check again'), findsOneWidget);
    });

    testWidgets('passes the beta preference and installs an available update',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      settings.setPrefBool(UpdateCenter.betaUpdatesKey, true);
      final Directory dir =
          Directory.systemTemp.createTempSync('movexa_update_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final File apk = File('${dir.path}${Platform.pathSeparator}app.apk');
      apk.writeAsBytesSync(<int>[1, 2, 3], flush: true);
      final _FakeUpdateService service = _FakeUpdateService(
        info: _info(version: '1.3.0-beta1', isPrerelease: true),
        downloadFile: apk,
      );
      await tester.pumpWidget(
        testApp(
          Scaffold(body: CheckUpdatesDialog(service: service)),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(service.lastIncludePrerelease, isTrue);
      expect(find.text('MOVEXA 1.3.0-beta1 is available'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('update-install')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('update-install')));
      await tester.pumpAndSettle();
      expect(service.installCalls, 1);
      expect(find.textContaining('Installer opened'), findsOneWidget);
    });

    testWidgets('failed check offers Retry', (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final _FakeUpdateService service = _FakeUpdateService();
      await tester.pumpWidget(
        testApp(
          Scaffold(body: CheckUpdatesDialog(service: service)),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('update-retry')), findsNothing);
      expect(find.text('Check again'), findsOneWidget);

      // A download error during the available phase exposes Retry.
      final Directory dir =
          Directory.systemTemp.createTempSync('movexa_update_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final File apk = File('${dir.path}${Platform.pathSeparator}app.apk');
      apk.writeAsBytesSync(<int>[1, 2, 3], flush: true);
      service
        ..info = _info()
        ..downloadFailures = 1
        ..downloadFile = apk;
      await tester.tap(find.text('Check again'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('update-install')));
      await tester.pumpAndSettle();
      expect(find.text('Network down'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('update-retry')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('update-retry')));
      await tester.pumpAndSettle();
      expect(service.installCalls, 1);
      expect(find.textContaining('Installer opened'), findsOneWidget);
    });
  });

  group('UpdateCenter startup flow', () {
    testWidgets('shows the popup once per session and Later snoozes it',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final _FakeUpdateService service = _FakeUpdateService(info: _info());

      await tester.pumpWidget(
        testApp(
          _UpdateHost(settings: settings, service: service),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Update available'), findsOneWidget);
      expect(UpdateCenter.checkedThisSession, isTrue);

      await tester.tap(find.byKey(const ValueKey<String>('update-later')));
      await tester.pumpAndSettle();
      expect(find.text('Update available'), findsNothing);
      expect(UpdateCenter.isSnoozedForSession('1.2.0'), isTrue);
      expect(UpdateCenter.checkedThisSession, isTrue);

      // Same session: the check does not run again.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        testApp(
          _UpdateHost(settings: settings, service: service),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(service.checkCalls, 1);
      expect(find.text('Update available'), findsNothing);
    });

    testWidgets('Skip prevents the popup from appearing again',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final _FakeUpdateService service = _FakeUpdateService(info: _info());

      await tester.pumpWidget(
        testApp(
          _UpdateHost(settings: settings, service: service),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('update-skip')));
      await tester.pumpAndSettle();
      expect(find.text('Update available'), findsNothing);

      // Next session: skipped version stays hidden.
      UpdateCenter.resetSessionForTest();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        testApp(
          _UpdateHost(settings: settings, service: service),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(service.checkCalls, 2);
      expect(find.text('Update available'), findsNothing);
    });

    testWidgets('Later shows the popup again in the next session',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final _FakeUpdateService service = _FakeUpdateService(info: _info());

      await tester.pumpWidget(
        testApp(
          _UpdateHost(settings: settings, service: service),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('update-later')));
      await tester.pumpAndSettle();

      UpdateCenter.resetSessionForTest();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        testApp(
          _UpdateHost(settings: settings, service: service),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(service.checkCalls, 2);
      expect(find.text('Update available'), findsOneWidget);
    });

    testWidgets('honours the beta preference when checking',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      settings.setPrefBool(UpdateCenter.betaUpdatesKey, true);
      final _FakeUpdateService service = _FakeUpdateService(
        info: _info(version: '1.3.0-beta1', isPrerelease: true),
      );
      await tester.pumpWidget(
        testApp(
          _UpdateHost(settings: settings, service: service),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(service.lastIncludePrerelease, isTrue);
      expect(find.text('Version 1.3.0-beta1'), findsOneWidget);
      expect(find.text('Beta'), findsOneWidget);
    });

    testWidgets('stays silent when no update is available',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final _FakeUpdateService service = _FakeUpdateService();
      await tester.pumpWidget(
        testApp(
          _UpdateHost(settings: settings, service: service),
          settings,
        ),
      );
      await tester.pumpAndSettle();
      expect(service.checkCalls, 1);
      expect(find.text('Update available'), findsNothing);
      expect(find.text('host'), findsOneWidget);
    });
  });
}
