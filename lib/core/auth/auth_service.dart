import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Google account shown on the profile picker.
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
    if (parts.isEmpty) return 'G';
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

/// A user-facing Google/Firebase sign-in failure.
class MovexaAuthException implements Exception {
  const MovexaAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Google sign-in backed by Firebase Authentication.
///
/// The account is optional: MOVEXA keeps working with the local guest profile
/// when Firebase is not configured or the device is offline. Widget tests use
/// [debugSignIn] and [debugSignOut] so they never touch the platform channels.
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

  /// Test seam: replaces the real Google/Firebase call when set.
  @visibleForTesting
  Future<MovexaAccount?> Function()? debugSignIn;

  /// Test seam: replaces the real sign-out when set.
  @visibleForTesting
  Future<void> Function()? debugSignOut;

  bool get isAvailable => _firebaseReady || debugSignIn != null;

  /// Initialises Firebase once. Failures leave the app fully usable as a
  /// local guest profile; the login button then shows a configuration gate.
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

  MovexaAccount? _fromFirebase(firebase.User? user) {
    if (user == null) return null;
    final String email = user.email ?? '';
    final String name = (user.displayName ?? '').trim();
    return MovexaAccount(
      uid: user.uid,
      displayName:
          name.isEmpty ? (email.isEmpty ? 'Google user' : email) : name,
      email: email,
      photoUrl: user.photoURL,
    );
  }
}
