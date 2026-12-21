import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/auth/auth_service.dart';
import 'package:movexa/core/navigation/root_shell.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/profiles/profile_picker_screen.dart';

import 'test_harness.dart';

void main() {
  setUp(() {
    MovexaAuth.instance.account.value = null;
    MovexaAuth.instance.debugSignIn = null;
    MovexaAuth.instance.debugSignOut = null;
  });

  tearDown(() {
    MovexaAuth.instance.account.value = null;
    MovexaAuth.instance.debugSignIn = null;
    MovexaAuth.instance.debugSignOut = null;
  });

  testWidgets('S37 shows the reference layout without Kids Mode',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const ProfilePickerScreen(), settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Who’s watching?'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Manage profiles'), findsOneWidget);
    expect(find.text('Kids Mode'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('profile-settings')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('profile-login')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('profile-background-fade')),
      findsOneWidget,
    );

    final DecoratedBox fade = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey<String>('profile-background-fade')),
    );
    final BoxDecoration decoration = fade.decoration as BoxDecoration;
    final LinearGradient gradient = decoration.gradient! as LinearGradient;
    expect(gradient.stops, <double>[0, 0.34, 0.58, 1]);
    expect(gradient.colors[2], const Color(0xFF000000));
    expect(gradient.colors[3], const Color(0xFF000000));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('S37 selects the local profile and enters the shell',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const ProfilePickerScreen(), settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(settings.profileSelected, isTrue);
    expect(find.byType(RootShell), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-home')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('dock-menu')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('signed-in users add multiple profiles without logging in again',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    MovexaAuth.instance.account.value = const MovexaAccount(
      uid: 'uid-2',
      displayName: 'Ravi',
      email: 'ravi@example.com',
    );
    await tester.pumpWidget(testApp(const ProfilePickerScreen(), settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    for (final String name in <String>['Ravi', 'Mira']) {
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('profile-add')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('profile-add')));
      await pumpSettled(tester);
      expect(
        find.byKey(const ValueKey<String>('login-screen')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('edit-profile-screen')),
        findsOneWidget,
      );
      expect(find.text('Add profile'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey<String>('edit-profile-name')),
        name,
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('edit-profile-save')),
      );
      await pumpSettled(tester);
      expect(
        find.byKey(const ValueKey<String>('profile-picker-screen')),
        findsOneWidget,
      );
    }

    expect(
      settings.profiles.map((LocalProfile profile) => profile.name).toList(),
      <String>['You', 'Ravi', 'Mira'],
    );
    expect(find.text('Ravi'), findsWidgets);
    expect(find.text('Mira'), findsOneWidget);

    // Tapping a profile tile switches to that profile and enters the shell.
    final LocalProfile ravi = settings.profiles[1];
    await tester.tap(find.byKey(ValueKey<String>('profile-${ravi.id}')));
    await pumpSettled(tester);
    expect(find.byType(RootShell), findsOneWidget);
    expect(settings.activeLocalProfileId, ravi.id);
    expect(settings.profileName, 'Ravi');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('S37 opens login, signup and profile editing screens',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const ProfilePickerScreen(), settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    expect(MovexaAuth.instance.isAvailable, isFalse);
    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Not configured'), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('profile-login')));
    await pumpSettled(tester);
    expect(find.byKey(const ValueKey<String>('login-screen')), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('login-back')));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('profile-picker-screen')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('profile-add')));
    await pumpSettled(tester);
    expect(find.byKey(const ValueKey<String>('login-screen')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('login-back')));
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('profile-picker-screen')),
      findsOneWidget,
    );

    await tester.tap(find.text('Manage profiles'));
    await pumpSettled(tester);
    expect(find.byKey(const ValueKey<String>('login-screen')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('login-back')));
    await pumpSettled(tester);
    expect(find.text('Who’s watching?'), findsOneWidget);

    expect(settings.profileSelected, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('S37 signs in and out with an account',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    MovexaAuth.instance.debugSignIn = () async => const MovexaAccount(
          uid: 'uid-1',
          displayName: 'Asha Rao',
          email: 'asha@example.com',
        );
    MovexaAuth.instance.debugSignOut = () async {};

    await tester.pumpWidget(testApp(const ProfilePickerScreen(), settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Google'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('profile-login')));
    await pumpSettled(tester);
    expect(find.byKey(const ValueKey<String>('login-screen')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('login-google')));
    await pumpSettled(tester);

    expect(
      find.byKey(const ValueKey<String>('profile-picker-screen')),
      findsOneWidget,
    );
    expect(find.text('Signed in'), findsOneWidget);
    expect(find.text('Asha Rao'), findsOneWidget);
    expect(find.text('Signed in as Asha Rao.'), findsOneWidget);
    expect(MovexaAuth.instance.account.value?.email, 'asha@example.com');

    await tester.tap(find.byKey(const ValueKey<String>('profile-login')));
    await pumpSettled(tester);
    expect(find.textContaining('asha@example.com'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await pumpSettled(tester);

    expect(MovexaAuth.instance.account.value, isNull);
    expect(find.text('Signed out. Local profile is still active.'),
        findsOneWidget);
    expect(find.text('Google'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('S37 gear opens Settings', (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(testApp(const ProfilePickerScreen(), settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    await tester.tap(
      find.byKey(const ValueKey<String>('profile-settings')),
    );
    await pumpSettled(tester);
    expect(
      find.byKey(const ValueKey<String>('settings-search')),
      findsOneWidget,
    );

    await tester.pageBack();
    await pumpSettled(tester);
    expect(find.text('Who’s watching?'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('S37 opened from Profile returns instead of replacing the shell',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    final AppSettingsController settings = await testSettings();
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (BuildContext context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                key: const ValueKey<String>('open-picker'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const ProfilePickerScreen(returnToProfile: true),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
        settings,
      ),
    );
    await tester.tap(find.byKey(const ValueKey<String>('open-picker')));
    await pumpSettled(tester);
    expect(find.text('Who’s watching?'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('profile-back')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('profile-you')));
    await pumpSettled(tester);
    expect(find.byKey(const ValueKey<String>('open-picker')), findsOneWidget);
    expect(find.byType(RootShell), findsNothing);
    expect(settings.profileSelected, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
