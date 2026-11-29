import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/navigation/app_route.dart';
import 'package:movexa/core/navigation/route_stub_screen.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/ui/brand_mark.dart';

import 'test_harness.dart';

void main() {
  test('CR-06 launcher and brand assets are present at every density', () {
    expect(File(BrandMark.asset).existsSync(), isTrue);
    expect(File(BrandMark.asset).lengthSync(), greaterThan(0));

    const List<String> densities = <String>[
      'mdpi',
      'hdpi',
      'xhdpi',
      'xxhdpi',
      'xxxhdpi',
    ];
    for (final String density in densities) {
      for (final String name in <String>[
        'ic_launcher',
        'ic_launcher_round',
        'ic_launcher_foreground',
        'ic_launcher_monochrome',
      ]) {
        final File file = File(
          'android/app/src/main/res/mipmap-$density/$name.png',
        );
        expect(file.existsSync(), isTrue, reason: '$density/$name');
        expect(file.lengthSync(), greaterThan(0), reason: '$density/$name');
      }
    }

    final String adaptive = File(
      'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
    ).readAsStringSync();
    expect(adaptive, contains('<foreground'));
    expect(adaptive, contains('<monochrome'));

    final String manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
    expect(manifest, contains('android:roundIcon="@mipmap/ic_launcher_round"'));
  });

  testWidgets('CR-06 BrandMark renders the supplied X asset',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const BrandMark(size: 32), settings));
    await tester.pump();

    final Image image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, BrandMark.asset);
  });

  testWidgets('CR-11 Sources stays an inert placeholder',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(
        const RouteStubScreen(route: AppRoute.s16Sources, isTab: true),
        settings,
      ),
    );
    await tester.pump();

    expect(find.text('Sources'), findsOneWidget);
    expect(find.text('Route placeholder'), findsOneWidget);
    expect(find.text('Coming in a later phase'), findsOneWidget);
    expect(find.textContaining('Install'), findsNothing);
    expect(find.textContaining('repository'), findsNothing);
  });
}
