import 'package:flutter/foundation.dart';

import '../settings/app_settings.dart';

/// Token authority boundary for the companion shelf.
///
/// The real ledger is server-authoritative later. Debug and profile builds get
/// a local mock that a developer can grant tokens to; release builds are
/// read-only and show the "coming with accounts" copy instead of a spend
/// button.
abstract interface class TokenService {
  int get balance;

  /// True only for the local mock ledger.
  bool get isMock;

  /// Attempts to spend [amount]. Returns false when the balance is short or
  /// the build is read-only. A successful spend persists immediately.
  bool spend(int amount);
}

/// Debug/profile mock ledger. Persisted in the same local preference store as
/// the rest of the app so a relaunch keeps the granted balance.
class MockTokenService implements TokenService {
  MockTokenService(this.settings);

  static const String prefKey = 'companion.mockTokens';

  final AppSettingsController settings;

  @override
  int get balance => settings.getPref<int>(prefKey, 0);

  @override
  bool get isMock => true;

  /// DEV-only grant. Returns the new balance.
  int grant(int amount) {
    final int next = balance + amount;
    settings.setPrefInt(prefKey, next);
    return next;
  }

  @override
  bool spend(int amount) {
    if (amount <= 0) return false;
    final int current = balance;
    if (current < amount) return false;
    settings.setPrefInt(prefKey, current - amount);
    return true;
  }
}

/// Release-build ledger. It never invents a balance and never spends.
class ReadOnlyTokenService implements TokenService {
  const ReadOnlyTokenService();

  @override
  int get balance => 0;

  @override
  bool get isMock => false;

  @override
  bool spend(int amount) => false;
}

/// The build decides which authority exists. `kReleaseMode` is the only
/// branch that removes the mock ledger.
TokenService createTokenService(AppSettingsController settings) {
  if (kReleaseMode) return const ReadOnlyTokenService();
  return MockTokenService(settings);
}
