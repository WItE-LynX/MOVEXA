import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/core/auth/auth_service.dart';
import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/features/auth/account_screen.dart';
import 'package:movexa/features/auth/login_screen.dart';
import 'package:movexa/features/auth/signup_screen.dart';

import 'test_harness.dart';

/// 1x1 transparent PNG so the signup preview can decode a real image.
final List<int> _tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk'
  'YAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

void main() {
  tearDown(() {
    final MovexaAuth auth = MovexaAuth.instance;
    auth.account.value = null;
    auth.debugSignIn = null;
    auth.debugSignOut = null;
    auth.debugSignUpWithEmail = null;
    auth.debugSignInWithEmail = null;
    auth.debugSendPasswordReset = null;
  });

  test('validateEmail accepts normal addresses and rejects bad input', () {
    expect(MovexaAuth.validateEmail(''), 'Enter your email address.');
    expect(MovexaAuth.validateEmail('   '), 'Enter your email address.');
    expect(
      MovexaAuth.validateEmail('not-an-email'),
      'Enter a valid email address.',
    );
    expect(
      MovexaAuth.validateEmail('a@b'),
      'Enter a valid email address.',
    );
    expect(MovexaAuth.validateEmail('a@b.c'), isNull);
    expect(MovexaAuth.validateEmail('  user@example.com '), isNull);
  });

  group('LoginScreen', () {
    testWidgets('renders reference copy and validates fields',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const LoginScreen(), settings));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('login-screen')), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(
        find.text('Sign in to sync your list across devices.'),
        findsOneWidget,
      );
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text("Don't have an account?"), findsOneWidget);
      expect(find.text('Sign up'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('login-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Enter your email address.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('login-email')),
        'bad-email',
      );
      await tester.tap(find.byKey(const ValueKey<String>('login-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('login-email')),
        'asha@example.com',
      );
      await tester.tap(find.byKey(const ValueKey<String>('login-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Enter your password.'), findsOneWidget);
    });

    testWidgets('signs in with email through the debug seam',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      String? seenEmail;
      String? seenPassword;
      MovexaAuth.instance.debugSignInWithEmail =
          (String email, String password) async {
        seenEmail = email;
        seenPassword = password;
        return const MovexaAccount(
          uid: 'u1',
          displayName: 'Asha Rao',
          email: 'asha@example.com',
        );
      };

      await tester.pumpWidget(testApp(const LoginScreen(), settings));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('login-email')),
        'asha@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('login-password')),
        'secret123',
      );
      await tester.tap(find.byKey(const ValueKey<String>('login-submit')));
      await tester.pumpAndSettle();

      expect(seenEmail, 'asha@example.com');
      expect(seenPassword, 'secret123');
      expect(MovexaAuth.instance.account.value?.displayName, 'Asha Rao');
      expect(find.text('Signed in as Asha Rao.'), findsOneWidget);
    });

    testWidgets('shows a friendly error when credentials are rejected',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      MovexaAuth.instance.debugSignInWithEmail =
          (String email, String password) async => null;

      await tester.pumpWidget(testApp(const LoginScreen(), settings));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('login-email')),
        'asha@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('login-password')),
        'wrongpass',
      );
      await tester.tap(find.byKey(const ValueKey<String>('login-submit')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('login-error')),
        findsOneWidget,
      );
      expect(find.text('Email or password is incorrect.'), findsOneWidget);
      expect(MovexaAuth.instance.account.value, isNull);
    });

    testWidgets('keeps Google sign-in working', (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      MovexaAuth.instance.debugSignIn = () async => const MovexaAccount(
            uid: 'g1',
            displayName: 'Google User',
            email: 'g@example.com',
          );

      await tester.pumpWidget(testApp(const LoginScreen(), settings));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('login-google')));
      await tester.pumpAndSettle();

      expect(MovexaAuth.instance.account.value?.email, 'g@example.com');
      expect(find.text('Signed in as Google User.'), findsOneWidget);
    });

    testWidgets('opens signup and swaps the screen',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(testApp(const LoginScreen(), settings));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('login-signup-link')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('signup-screen')), findsOneWidget);
      expect(find.text('Create account'), findsWidgets);
    });

    testWidgets('reset password dialog sends a link and cancels cleanly',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final List<String> sent = <String>[];
      MovexaAuth.instance.debugSendPasswordReset = (String email) async {
        sent.add(email);
      };

      await tester.pumpWidget(testApp(const LoginScreen(), settings));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('login-email')),
        'asha@example.com',
      );

      await tester.tap(find.byKey(const ValueKey<String>('login-forgot')));
      await tester.pumpAndSettle();
      expect(find.text('Reset password'), findsOneWidget);
      expect(
        find.text(
          "Enter your account email and we'll send a link to set a new "
          'password.',
        ),
        findsOneWidget,
      );
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Send link'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('reset-cancel')));
      await tester.pumpAndSettle();
      expect(find.text('Reset password'), findsNothing);
      expect(sent, isEmpty);

      await tester.tap(find.byKey(const ValueKey<String>('login-forgot')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('reset-send')));
      await tester.pumpAndSettle();
      expect(sent, <String>['asha@example.com']);
      expect(find.text('Reset password'), findsNothing);
      expect(
        find.text(
          'Password reset link sent to asha@example.com. Check your inbox.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('reset dialog validates the email', (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final List<String> sent = <String>[];
      MovexaAuth.instance.debugSendPasswordReset = (String email) async {
        sent.add(email);
      };

      await tester.pumpWidget(testApp(const LoginScreen(), settings));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('login-forgot')));
      await tester.pumpAndSettle();
      expect(find.text('Reset password'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('reset-email')),
        'nope',
      );
      await tester.tap(find.byKey(const ValueKey<String>('reset-send')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('reset-error')),
        findsOneWidget,
      );
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(sent, isEmpty);
    });
  });

  group('SignupScreen', () {
    testWidgets('renders reference copy and validates fields',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          SignupScreen(imagePicker: (_) async => null),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('signup-screen')), findsOneWidget);
      expect(find.text('Create account'), findsWidgets);
      expect(
        find.text('Save your list and continue watching anywhere.'),
        findsOneWidget,
      );
      expect(find.text('Add photo'), findsOneWidget);
      expect(find.text('Already have an account?'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('signup-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Enter your name.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('signup-name')),
        'Asha Rao',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('signup-email')),
        'bad',
      );
      await tester.tap(find.byKey(const ValueKey<String>('signup-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('signup-email')),
        'asha@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('signup-password')),
        'short',
      );
      await tester.tap(find.byKey(const ValueKey<String>('signup-submit')));
      await tester.pumpAndSettle();
      expect(
        find.text('Password must be at least 8 characters.'),
        findsOneWidget,
      );
    });

    testWidgets('creates an account and saves a picked local photo',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      final Directory dir =
          Directory.systemTemp.createTempSync('movexa_signup_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final File photo = File('${dir.path}${Platform.pathSeparator}avatar.png');
      photo.writeAsBytesSync(_tinyPng, flush: true);

      String? seenName;
      String? seenEmail;
      String? seenPassword;
      MovexaAuth.instance.debugSignUpWithEmail =
          (String name, String email, String password) async {
        seenName = name;
        seenEmail = email;
        seenPassword = password;
        return const MovexaAccount(
          uid: 'new-1',
          displayName: 'Asha Rao',
          email: 'asha@example.com',
        );
      };

      await tester.pumpWidget(
        testApp(
          SignupScreen(imagePicker: (_) async => photo.path),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('signup-photo')));
      await tester.pumpAndSettle();
      expect(find.text('Change photo'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('signup-name')),
        'Asha Rao',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('signup-email')),
        'asha@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('signup-password')),
        'secret123',
      );
      await tester.tap(find.byKey(const ValueKey<String>('signup-submit')));
      await tester.pumpAndSettle();

      expect(seenName, 'Asha Rao');
      expect(seenEmail, 'asha@example.com');
      expect(seenPassword, 'secret123');
      expect(MovexaAuth.instance.account.value?.uid, 'new-1');
      expect(settings.profileAvatarPath, photo.path);
      expect(find.text('Account created. Signed in as Asha Rao.'), findsOneWidget);
    });

    testWidgets('opens login from the footer link', (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          SignupScreen(imagePicker: (_) async => null),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('signup-login-link')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('login-screen')), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('shows an error when the picker fails',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      await tester.pumpWidget(
        testApp(
          SignupScreen(imagePicker: (_) async => throw StateError('denied')),
          settings,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('signup-photo')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('signup-error')),
        findsOneWidget,
      );
      expect(find.text('Could not open the photo picker. Try again.'),
          findsOneWidget);
    });
  });

  group('AccountScreen', () {
    testWidgets('offers login, signup and Google when signed out',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      MovexaAuth.instance.debugSignIn = () async => const MovexaAccount(
            uid: 'g2',
            displayName: 'Google User',
            email: 'g@example.com',
          );

      await tester.pumpWidget(testApp(const AccountScreen(), settings));
      await tester.pumpAndSettle();
      expect(find.text('Account & sign-in'), findsOneWidget);
      expect(find.text('Sign in to MOVEXA'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('account-login')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('login-screen')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('login-back')));
      await tester.pumpAndSettle();
      expect(find.text('Sign in to MOVEXA'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('account-signup')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('signup-screen')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('signup-back')));
      await tester.pumpAndSettle();
      expect(find.text('Sign in to MOVEXA'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('account-google')));
      await tester.pumpAndSettle();
      expect(find.text('Signed in as Google User.'), findsOneWidget);
      expect(find.text('Google User'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('account-signout')), findsOneWidget);
    });

    testWidgets('signs out through the confirmation dialog',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      MovexaAuth.instance.account.value = const MovexaAccount(
        uid: 'u2',
        displayName: 'Asha Rao',
        email: 'asha@example.com',
      );
      MovexaAuth.instance.debugSignOut = () async {};

      await tester.pumpWidget(testApp(const AccountScreen(), settings));
      await tester.pumpAndSettle();
      expect(find.text('Asha Rao'), findsOneWidget);
      expect(find.text('asha@example.com'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('account-signout')));
      await tester.pumpAndSettle();
      expect(find.text('Sign out?'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(MovexaAuth.instance.account.value, isNotNull);

      await tester.tap(find.byKey(const ValueKey<String>('account-signout')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out').last);
      await tester.pumpAndSettle();
      expect(MovexaAuth.instance.account.value, isNull);
      expect(find.text('Sign in to MOVEXA'), findsOneWidget);
      expect(
        find.text('Signed out. Local profile is still active.'),
        findsOneWidget,
      );
    });

    testWidgets('login result returns to account and updates it',
        (WidgetTester tester) async {
      usePhoneSize(tester);
      final AppSettingsController settings = await testSettings();
      MovexaAuth.instance.debugSignInWithEmail =
          (String email, String password) async => const MovexaAccount(
                uid: 'u3',
                displayName: 'Asha Rao',
                email: 'asha@example.com',
              );

      await tester.pumpWidget(testApp(const AccountScreen(), settings));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('account-login')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('login-email')),
        'asha@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('login-password')),
        'secret123',
      );
      await tester.tap(find.byKey(const ValueKey<String>('login-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Sign in to MOVEXA'), findsNothing);
      expect(find.text('Asha Rao'), findsOneWidget);
      expect(find.text('Signed in as Asha Rao.'), findsOneWidget);
    });
  });
}
