import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../settings/app_settings.dart';

enum TokenEntryKind { earned, spent, granted }

/// One append-only row in the local mock ledger.
class TokenLedgerEntry {
  const TokenLedgerEntry({
    required this.id,
    required this.title,
    required this.detail,
    required this.at,
    required this.kind,
    required this.delta,
  });

  final String id;
  final String title;
  final String detail;
  final DateTime at;
  final TokenEntryKind kind;
  final int delta;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'title': title,
        'detail': detail,
        'at': at.toIso8601String(),
        'kind': kind.name,
        'delta': delta,
      };

  static TokenLedgerEntry? fromJson(Object? value) {
    if (value is! Map) return null;
    final Object? at = value['at'];
    final Object? kind = value['kind'];
    if (at is! String || kind is! String) return null;
    final DateTime? parsed = DateTime.tryParse(at);
    TokenEntryKind? parsedKind;
    for (final TokenEntryKind entry in TokenEntryKind.values) {
      if (entry.name == kind) parsedKind = entry;
    }
    if (parsed == null || parsedKind == null) return null;
    return TokenLedgerEntry(
      id: value['id'] is String ? value['id'] as String : at,
      title: value['title'] is String ? value['title'] as String : 'Token row',
      detail: value['detail'] is String ? value['detail'] as String : '',
      at: parsed,
      kind: parsedKind,
      delta: value['delta'] is int ? value['delta'] as int : 0,
    );
  }
}

/// Token authority boundary for the tokens tab and the companion shelf.
///
/// The real ledger is server-authoritative later. Debug and profile builds get
/// a local mock that a developer can grant or simulate tokens to; release
/// builds are read-only and show the "coming with accounts" copy instead of a
/// spend or redeem button.
abstract interface class TokenService {
  int get balance;

  /// True only for the local mock ledger.
  bool get isMock;

  int get earnedToday;

  int get dailyCap;

  DateTime? get premiumUntil;

  bool get premiumActive;

  List<TokenLedgerEntry> get history;

  /// Attempts to spend [amount]. Returns false when the balance is short or
  /// the build is read-only. A successful spend persists immediately.
  bool spend(
    int amount, {
    String title = 'Tokens spent',
    String detail = '',
  });

  /// Redeems [tokens] for [days] of Premium. Release builds refuse.
  bool redeemPremium({required int tokens, required int days});
}

/// Debug/profile mock ledger. Persisted in the same local preference store as
/// the rest of the app so a relaunch keeps the granted balance.
class MockTokenService implements TokenService {
  MockTokenService(this.settings);

  static const String balanceKey = 'tokens.balance';
  static const String earnedDayKey = 'tokens.earnedDay';
  static const String earnedTodayKey = 'tokens.earnedToday';
  static const String premiumUntilKey = 'tokens.premiumUntil';
  static const String historyKey = 'tokens.history';
  static const String legacyCompanionKey = 'companion.mockTokens';

  static const int cap = 15;
  static const int historyLimit = 120;

  final AppSettingsController settings;

  @override
  int get balance => settings.getPref<int>(balanceKey, 0);

  @override
  bool get isMock => true;

  @override
  int get dailyCap => cap;

  @override
  int get earnedToday {
    if (settings.getPref<String>(earnedDayKey, '') != _today) return 0;
    return settings.getPref<int>(earnedTodayKey, 0).clamp(0, cap);
  }

  String get _today {
    final DateTime now = DateTime.now();
    final String month = now.month.toString().padLeft(2, '0');
    final String day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }

  @override
  DateTime? get premiumUntil {
    final String raw = settings.getPref<String>(premiumUntilKey, '');
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  @override
  bool get premiumActive {
    final DateTime? until = premiumUntil;
    return until != null && until.isAfter(DateTime.now());
  }

  @override
  List<TokenLedgerEntry> get history {
    final String raw = settings.getPref<String>(historyKey, '');
    if (raw.isEmpty) return const <TokenLedgerEntry>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return const <TokenLedgerEntry>[];
      final List<TokenLedgerEntry> rows = <TokenLedgerEntry>[];
      for (final Object? value in decoded) {
        final TokenLedgerEntry? entry = TokenLedgerEntry.fromJson(value);
        if (entry != null) rows.add(entry);
      }
      return rows;
    } on FormatException {
      return const <TokenLedgerEntry>[];
    }
  }

  void _log({
    required String title,
    required String detail,
    required TokenEntryKind kind,
    required int delta,
  }) {
    final DateTime now = DateTime.now();
    final TokenLedgerEntry entry = TokenLedgerEntry(
      id: '${now.microsecondsSinceEpoch}',
      title: title,
      detail: detail,
      at: now,
      kind: kind,
      delta: delta,
    );
    final List<TokenLedgerEntry> rows = <TokenLedgerEntry>[
      entry,
      ...history,
    ].take(historyLimit).toList(growable: false);
    settings.setPrefString(
      historyKey,
      jsonEncode(rows.map((TokenLedgerEntry row) => row.toJson()).toList()),
    );
  }

  void _setBalance(int value) {
    settings.setPrefInt(balanceKey, value.clamp(0, 999999));
  }

  /// DEV-only grant. Returns the new balance.
  int grant(int amount, {String reason = 'Dev grant'}) {
    if (amount <= 0) return balance;
    _setBalance(balance + amount);
    _log(
      title: reason,
      detail: 'Local mock ledger',
      kind: TokenEntryKind.granted,
      delta: amount,
    );
    return balance;
  }

  /// DEV-only simulated watch credit. Applies the CR-44 formula against the
  /// daily cap; it never runs in release.
  int simulateWatch(int minutes, {String title = 'Watch reward'}) {
    if (minutes <= 0) return 0;
    final int formula = ((2 * minutes) - 15) ~/ 15;
    if (formula <= 0) return 0;
    final int remaining = (cap - earnedToday).clamp(0, cap);
    final int credit = formula < remaining ? formula : remaining;
    if (credit <= 0) return 0;
    final int today = earnedToday + credit;
    settings.setPrefString(earnedDayKey, _today);
    settings.setPrefInt(earnedTodayKey, today);
    _setBalance(balance + credit);
    _log(
      title: title,
      detail: '$minutes min watched · $formula token formula',
      kind: TokenEntryKind.earned,
      delta: credit,
    );
    return credit;
  }

  @override
  bool spend(
    int amount, {
    String title = 'Tokens spent',
    String detail = '',
  }) {
    if (amount <= 0) return false;
    final int current = balance;
    if (current < amount) return false;
    _setBalance(current - amount);
    _log(
      title: title,
      detail: detail,
      kind: TokenEntryKind.spent,
      delta: -amount,
    );
    return true;
  }

  @override
  bool redeemPremium({required int tokens, required int days}) {
    if (tokens <= 0 || days <= 0) return false;
    if (!spend(
      tokens,
      title: 'Premium redeemed',
      detail: '$days days',
    )) {
      return false;
    }
    final DateTime now = DateTime.now();
    final DateTime base = premiumActive ? premiumUntil! : now;
    settings.setPrefString(
      premiumUntilKey,
      base.add(Duration(days: days)).toIso8601String(),
    );
    return true;
  }

  /// DEV-only reset for repeatable device checks.
  void resetMock() {
    settings.resetPrefs(<String>[
      balanceKey,
      earnedDayKey,
      earnedTodayKey,
      premiumUntilKey,
      historyKey,
    ]);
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
  int get earnedToday => 0;

  @override
  int get dailyCap => 15;

  @override
  DateTime? get premiumUntil => null;

  @override
  bool get premiumActive => false;

  @override
  List<TokenLedgerEntry> get history => const <TokenLedgerEntry>[];

  @override
  bool spend(
    int amount, {
    String title = 'Tokens spent',
    String detail = '',
  }) =>
      false;

  @override
  bool redeemPremium({required int tokens, required int days}) => false;
}

/// The build decides which authority exists. `kReleaseMode` is the only
/// branch that removes the mock ledger.
TokenService createTokenService(AppSettingsController settings) {
  if (kReleaseMode) return const ReadOnlyTokenService();
  return MockTokenService(settings);
}
