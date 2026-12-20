import 'package:flutter/material.dart';

/// Root scaffold messenger for services that have no screen-level context.
///
/// Foreground push messages are surfaced here instead of dropping them: FCM
/// only paints system notifications automatically while the app is backgrounded.
final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>(debugLabel: 'app-messenger');
