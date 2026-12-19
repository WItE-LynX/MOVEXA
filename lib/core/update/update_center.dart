import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../settings/app_settings.dart';
import 'update_dialogs.dart';
import 'update_service.dart';

/// Startup update checks and the beta-channel preference.
///
/// One silent check runs per app session. Network failures are ignored, a
/// skipped version is stored permanently in SharedPreferences, and Later
/// snoozes the release until the next session.
class UpdateCenter {
  UpdateCenter._();

  /// Global setting key wired to the Beta updates switch in About.
  static const String betaUpdatesKey = 'app.betaUpdates';

  /// SharedPreferences key holding the skipped release version.
  static const String skippedVersionKey = updateSkippedVersionKey;

  static bool _checkedThisSession = false;
  static final Set<String> _snoozedThisSession = <String>{};

  /// Beta channel reader shared by startup and manual checks.
  static bool betaEnabled(AppSettingsController settings) =>
      settings.getPref<bool>(betaUpdatesKey, false);

  @visibleForTesting
  static void resetSessionForTest() {
    _checkedThisSession = false;
    _snoozedThisSession.clear();
  }

  @visibleForTesting
  static bool get checkedThisSession => _checkedThisSession;

  static bool isSnoozedForSession(String version) =>
      _snoozedThisSession.contains(version);

  static void snoozeForSession(String version) {
    _snoozedThisSession.add(version);
  }

  /// Checks for an update once per session and shows the popup when a newer,
  /// non-skipped release exists. Never throws.
  static Future<void> maybeShowAtStartup(
    BuildContext context,
    AppSettingsController settings, {
    UpdateService? service,
  }) async {
    if (_checkedThisSession) return;
    _checkedThisSession = true;
    try {
      final UpdateService svc = service ?? UpdateService();
      final UpdateInfo? info = await svc.checkForUpdate(
        includePrerelease: betaEnabled(settings),
      );
      if (info == null) return;
      SharedPreferences? prefs;
      try {
        prefs = await SharedPreferences.getInstance();
      } catch (_) {
        prefs = null;
      }
      final String? skipped = prefs?.getString(skippedVersionKey);
      if (skipped != null && skipped == info.version) return;
      if (_snoozedThisSession.contains(info.version)) return;
      if (!context.mounted) return;
      final UpdateDialogChoice? choice = await showDialog<UpdateDialogChoice>(
        context: context,
        useRootNavigator: true,
        builder: (_) => UpdateAvailableDialog(
          info: info,
          service: svc,
        ),
      );
      if (choice == UpdateDialogChoice.later) {
        _snoozedThisSession.add(info.version);
      }
    } catch (_) {
      // Startup update checks stay silent on any failure.
    }
  }
}
