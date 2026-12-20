import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Account shown on the profile picker and in Settings.
@immutable
class MovexaAccount {
  const MovexaAccount({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl,
  });

  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;

  String get initials {
    final String name = displayName.trim().isEmpty ? email : displayName;
    final List<String> parts = name
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'M';
    if (parts.length == 1) {
      return _initial(parts.first);
    }
    return (_initial(parts.first) + _initial(parts.last)).toUpperCase();
  }

  String _initial(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) return '';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }
}

/// A user-facing account / authentication failure.
class MovexaAuthException implements Exception {
  const MovexaAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Google and email sign-in backed by Firebase Authentication.
///
/// The account is optional: MOVEXA keeps working with the local guest profile
/// when Firebase is not configured or the device is offline. Widget tests use
/// the [debugSignIn], [debugSignUpWithEmail], [debugSignInWithEmail] and
/// [debugSendPasswordReset] seams so they never touch platform channels.
class MovexaAuth {
  MovexaAuth._();

  static final MovexaAuth instance = MovexaAuth._();

  /// The signed-in account, or null for the local guest profile.
  final ValueNotifier<MovexaAccount?> account =
      ValueNotifier<MovexaAccount?>(null);

  bool _firebaseReady = false;
  bool _googleReady = false;
  bool _started = false;
  Object? _initError;

  /// Test seam: replaces the real Google sign-in call when set.
  @visibleForTesting
  Future<MovexaAccount?> Function()? debugSignIn;

  /// Test seam: replaces the real sign-out when set.
  @visibleForTesting
  Future<void> Function()? debugSignOut;

  /// Test seam: replaces Firebase email account creation when set.
  @visibleForTesting
  Future<MovexaAccount?> Function(String name, String email, String password)?
      debugSignUpWithEmail;

  /// Test seam: replaces Firebase email/password sign-in when set.
  @visibleForTesting
  Future<MovexaAccount?> Function(String email, String password)?
      debugSignInWithEmail;

  /// Test seam: replaces the password reset mail when set.
  @visibleForTesting
  Future<void> Function(String email)? debugSendPasswordReset;

  bool get isAvailable =>
      _firebaseReady ||
      debugSignIn != null ||
      debugSignUpWithEmail != null ||
      debugSignInWithEmail != null ||
      debugSendPasswordReset != null;

  /// Basic client-side email check shared by the auth screens.
  static String? validateEmail(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) return 'Enter your email address.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  /// Initialises Firebase once. Failures leave the app fully usable as a
  /// local guest profile; the auth screens then show a clear message.
  Future<void> initialize() async {
    if (_started) return;
    _started = true;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      final firebase.FirebaseAuth auth = firebase.FirebaseAuth.instance;
      account.value = _fromFirebase(auth.currentUser);
      auth.authStateChanges().listen((firebase.User? user) {
        account.value = _fromFirebase(user);
      });
      _firebaseReady = true;
    } catch (error) {
      _initError = error;
      _firebaseReady = false;
      debugPrint('MOVEXA_AUTH Firebase unavailable: $error');
    }
  }

  /// Opens the Google account picker and signs the user into Firebase.
  Future<MovexaAccount> signInWithGoogle() async {
    final Future<MovexaAccount?> Function()? debug = debugSignIn;
    if (debug != null) {
      final MovexaAccount? fake = await debug();
      if (fake == null) {
        throw const MovexaAuthException(
          'Google sign-in was cancelled before an account was chosen.',
        );
      }
      account.value = fake;
      return fake;
    }
    if (!_firebaseReady) {
      throw MovexaAuthException(
        _initError == null
            ? 'Google sign-in is not configured for this build yet. Add '
                'android/app/google-services.json and enable the Google '
                'provider in Firebase Authentication.'
            : 'Firebase could not start, so Google sign-in is unavailable. '
                'Check the Firebase Android app and google-services.json.',
      );
    }
    try {
      if (!_googleReady) {
        await GoogleSignIn.instance.initialize();
        _googleReady = true;
      }
      final GoogleSignInAccount googleUser =
          await GoogleSignIn.instance.authenticate();
      final String? idToken = googleUser.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const MovexaAuthException(
          'Google did not return an ID token. Check that the Firebase project '
          'has a web OAuth client and the app signing fingerprint is added.',
        );
      }
      final firebase.OAuthCredential credential =
          firebase.GoogleAuthProvider.credential(idToken: idToken);
      final firebase.UserCredential result =
          await firebase.FirebaseAuth.instance.signInWithCredential(credential);
      final firebase.User? user = result.user;
      if (user == null) {
        throw const MovexaAuthException(
          'Firebase did not return a signed-in user.',
        );
      }
      final MovexaAccount signedIn = _fromFirebase(user)!;
      account.value = signedIn;
      return signedIn;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const MovexaAuthException('Google sign-in was cancelled.');
      }
      if (error.code == GoogleSignInExceptionCode.clientConfigurationError) {
        throw const MovexaAuthException(
          'Google sign-in is not configured for this signing key yet. In the '
          'Firebase console, enable Google under Authentication, add the '
          'release SHA-1 and SHA-256 fingerprints, then download '
          'google-services.json again.',
        );
      }
      throw MovexaAuthException(
        'Google sign-in failed (${error.code.name}). Check the Firebase '
        'Android app, signing fingerprints and web OAuth client.',
      );
    } on firebase.FirebaseAuthException catch (error) {
      if (error.code == 'operation-not-allowed') {
        throw const MovexaAuthException(
          'Google sign-in is disabled in Firebase Authentication. Enable the '
          'Google provider in the Firebase console, then try again.',
        );
      }
      if (error.code == 'invalid-credential') {
        throw const MovexaAuthException(
          'Firebase rejected the Google credential. Confirm the release '
          'signing fingerprints and the web OAuth client in the Firebase '
          'console.',
        );
      }
      throw MovexaAuthException(
        'Firebase sign-in failed (${error.code}). ${error.message ?? ''}'
            .trim(),
      );
    } on MovexaAuthException {
      rethrow;
    } catch (error) {
      throw MovexaAuthException('Google sign-in failed: $error');
    }
  }

  /// Creates an email/password account and signs the user in.
  Future<MovexaAccount> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final String cleanName = name.trim();
    final String cleanEmail = email.trim();
    if (cleanName.isEmpty) {
      throw const MovexaAuthException('Enter your name.');
    }
    final String? emailError = validateEmail(cleanEmail);
    if (emailError != null) throw MovexaAuthException(emailError);
    if (password.length < 8) {
      throw const MovexaAuthException(
        'Password must be at least 8 characters.',
      );
    }
    final Future<MovexaAccount?> Function(String, String, String)? debug =
        debugSignUpWithEmail;
    if (debug != null) {
      final MovexaAccount? fake = await debug(cleanName, cleanEmail, password);
      if (fake == null) {
        throw const MovexaAuthException('Account creation was cancelled.');
      }
      account.value = fake;
      return fake;
    }
    final firebase.FirebaseAuth auth = _requireFirebase('Email sign-up');
    try {
      final firebase.UserCredential result = await auth
          .createUserWithEmailAndPassword(
            email: cleanEmail,
            password: password,
          );
      final firebase.User? created = result.user;
      if (created == null) {
        throw const MovexaAuthException(
          'Firebase did not return the new account.',
        );
      }
      try {
        await created.updateDisplayName(cleanName);
        await created.reload();
      } catch (_) {
        // The account exists; a failed profile refresh keeps the typed name.
      }
      final firebase.User fresh = auth.currentUser ?? created;
      final MovexaAccount signedIn = MovexaAccount(
        uid: fresh.uid,
        displayName: cleanName,
        email: fresh.email ?? cleanEmail,
        photoUrl: fresh.photoURL,
      );
      account.value = signedIn;
      return signedIn;
    } on firebase.FirebaseAuthException catch (error) {
      throw _emailError(error, action: 'create your account');
    } on MovexaAuthException {
      rethrow;
    } catch (error) {
      throw MovexaAuthException('Account creation failed: $error');
    }
  }

  /// Signs in with an email and password.
  Future<MovexaAccount> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final String cleanEmail = email.trim();
    final String? emailError = validateEmail(cleanEmail);
    if (emailError != null) throw MovexaAuthException(emailError);
    if (password.isEmpty) {
      throw const MovexaAuthException('Enter your password.');
    }
    final Future<MovexaAccount?> Function(String, String)? debug =
        debugSignInWithEmail;
    if (debug != null) {
      final MovexaAccount? fake = await debug(cleanEmail, password);
      if (fake == null) {
        throw const MovexaAuthException('Email or password is incorrect.');
      }
      account.value = fake;
      return fake;
    }
    final firebase.FirebaseAuth auth = _requireFirebase('Email sign-in');
    try {
      final firebase.UserCredential result = await auth
          .signInWithEmailAndPassword(
            email: cleanEmail,
            password: password,
          );
      final firebase.User? user = result.user;
      if (user == null) {
        throw const MovexaAuthException(
          'Firebase did not return a signed-in user.',
        );
      }
      final MovexaAccount signedIn = _fromFirebase(user)!;
      account.value = signedIn;
      return signedIn;
    } on firebase.FirebaseAuthException catch (error) {
      throw _emailError(error, action: 'sign in');
    } on MovexaAuthException {
      rethrow;
    } catch (error) {
      throw MovexaAuthException('Sign-in failed: $error');
    }
  }

  /// Sends the Firebase password reset email.
  Future<void> sendPasswordReset(String email) async {
    final String cleanEmail = email.trim();
    final String? emailError = validateEmail(cleanEmail);
    if (emailError != null) throw MovexaAuthException(emailError);
    final Future<void> Function(String)? debug = debugSendPasswordReset;
    if (debug != null) {
      await debug(cleanEmail);
      return;
    }
    final firebase.FirebaseAuth auth = _requireFirebase('Password reset');
    try {
      await auth.sendPasswordResetEmail(email: cleanEmail);
    } on firebase.FirebaseAuthException catch (error) {
      throw _emailError(error, action: 'send the reset link');
    } on MovexaAuthException {
      rethrow;
    } catch (error) {
      throw MovexaAuthException('Could not send the reset link: $error');
    }
  }

  /// Signs out of Firebase and Google. The local profile is untouched.
  Future<void> signOut() async {
    final Future<void> Function()? debug = debugSignOut;
    if (debug != null) {
      await debug();
    } else {
      if (_firebaseReady) {
        await firebase.FirebaseAuth.instance.signOut();
      }
      if (_googleReady) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {
          // The Google session may already be gone; Firebase is authoritative.
        }
      }
    }
    account.value = null;
  }

  firebase.FirebaseAuth _requireFirebase(String action) {
    if (!_firebaseReady) {
      throw MovexaAuthException(
        _initError == null
            ? 'Could not $action: Firebase is not configured in this build '
                'yet. Add android/app/google-services.json and enable '
                'Email/Password in Firebase Authentication.'
            : 'Could not $action: Firebase did not start on this device. '
                'Check google-services.json and your connection.',
      );
    }
    return firebase.FirebaseAuth.instance;
  }

  MovexaAuthException _emailError(
    firebase.FirebaseAuthException error, {
    required String action,
  }) {
    switch (error.code) {
      case 'operation-not-allowed':
        return const MovexaAuthException(
          'Email/password sign-in is disabled in Firebase Authentication. '
          'Enable the Email/Password provider in the Firebase console, then '
          'try again.',
        );
      case 'email-already-in-use':
        return const MovexaAuthException(
          'An account already exists for that email. Log in instead or reset '
          'your password.',
        );
      case 'invalid-email':
        return const MovexaAuthException('Enter a valid email address.');
      case 'weak-password':
        return const MovexaAuthException(
          'Password must be at least 8 characters.',
        );
      case 'wrong-password':
      case 'invalid-credential':
        return const MovexaAuthException('Email or password is incorrect.');
      case 'user-not-found':
        return const MovexaAuthException(
          'No account was found for that email. Create an account first.',
        );
      case 'too-many-requests':
        return const MovexaAuthException(
          'Too many attempts. Wait a few minutes and try again.',
        );
      case 'network-request-failed':
        return const MovexaAuthException(
          'Network error. Check your connection and try again.',
        );
      default:
        final String detail = (error.message ?? '').trim();
        return MovexaAuthException(
          'Could not $action (${error.code}).'
          '${detail.isEmpty ? '' : ' $detail'}',
        );
    }
  }

  MovexaAccount? _fromFirebase(firebase.User? user) {
    if (user == null) return null;
    final String email = user.email ?? '';
    final String name = (user.displayName ?? '').trim();
    return MovexaAccount(
      uid: user.uid,
      displayName:
          name.isEmpty ? (email.isEmpty ? 'MOVEXA user' : email) : name,
      email: email,
      photoUrl: user.photoURL,
    );
  }
}
