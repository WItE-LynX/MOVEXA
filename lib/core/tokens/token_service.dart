import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../settings/app_settings.dart';

enum TokenEntryKind { earned, spent, granted, daily, ad, invite }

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

/// A claim result shared by daily rewards, ads and invites.
class RewardClaim {
  const RewardClaim({
    required this.ok,
    required this.amount,
    required this.unit,
    required this.message,
  });

  const RewardClaim.failed(this.message)
      : ok = false,
        amount = 0,
        unit = 'tokens';

  final bool ok;
  final int amount;

  /// `tokens` or `days`.
  final String unit;
  final String message;
}

/// The seven-day streak row and today's claim state.
class DailyRewardStatus {
  const DailyRewardStatus({
    required this.available,
    required this.claimedToday,
    required this.day,
    required this.amount,
    required this.bonus,
    required this.lastClaim,
  });

  final bool available;
  final bool claimedToday;

  /// Today's streak position, 1-7. After day 7 the cycle starts again at 1.
  final int day;
  final int amount;
  final int bonus;
  final DateTime? lastClaim;
}

/// Rewarded-ad state. No ad SDK exists in Batch A4.
class AdRewardStatus {
  const AdRewardStatus({
    required this.available,
    required this.adsToday,
    required this.dailyLimit,
    required this.cooldownRemaining,
    required this.kidsMode,
  });

  final bool available;
  final int adsToday;
  final int dailyLimit;
  final Duration cooldownRemaining;
  final bool kidsMode;

  bool get capped => adsToday >= dailyLimit;
  bool get coolingDown => cooldownRemaining > Duration.zero;
  bool get claimable => available && !kidsMode && !capped && !coolingDown;
}

/// Verified-invite state. The server will own successful invites later.
class InviteRewardStatus {
  const InviteRewardStatus({
    required this.available,
    required this.thisMonth,
    required this.monthlyLimit,
    required this.premiumDays,
    required this.premiumDaysLimit,
    required this.kidsMode,
  });

  final bool available;
  final int thisMonth;
  final int monthlyLimit;
  final int premiumDays;
  final int premiumDaysLimit;
  final bool kidsMode;

  bool get capped =>
      thisMonth >= monthlyLimit || premiumDays >= premiumDaysLimit;
  bool get claimable => available && !kidsMode && !capped;
}

/// Token authority boundary for the tokens tab and the companion shelf.
///
/// The real ledger is server-authoritative later. Debug and profile builds get
/// a local mock that a developer can exercise; release builds are read-only and
/// show the "coming with accounts" copy instead of earn or redeem actions.
abstract interface class TokenService {
  int get balance;

  /// True only for the local mock ledger.
  bool get isMock;

  DateTime? get premiumUntil;

  bool get premiumActive;

  List<TokenLedgerEntry> get history;

  DailyRewardStatus get dailyReward;

  AdRewardStatus get adReward;

  InviteRewardStatus get inviteReward;

  RewardClaim claimDailyReward();

  RewardClaim claimAdReward();

  /// Mock-only simulated verified invite. The server owns this in Batch B.
  RewardClaim claimInviteReward();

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
/// the rest of the app so a relaunch keeps the granted balance and streak.
class MockTokenService implements TokenService {
  MockTokenService(this.settings);

  static const String balanceKey = 'tokens.balance';
  static const String premiumUntilKey = 'tokens.premiumUntil';
  static const String historyKey = 'tokens.history';
  static const String legacyCompanionKey = 'companion.mockTokens';

  static const String clockKey = 'tokens.clock';
  static const String dailyLastKey = 'tokens.daily.last';
  static const String dailyDayKey = 'tokens.daily.day';
  static const String adsDayKey = 'tokens.ads.day';
  static const String adsCountKey = 'tokens.ads.count';
  static const String adsLastKey = 'tokens.ads.last';
  static const String invitesMonthKey = 'tokens.invites.month';
  static const String invitesCountKey = 'tokens.invites.count';
  static const String invitesDaysKey = 'tokens.invites.days';

  static const int dailyBase = 3;
  static const int dailyBonus = 7;
  static const int streakLength = 7;
  static const int adTokens = 1;
  static const int adDailyLimit = 5;
  static const Duration adCooldown = Duration(seconds: 30);
  static const int inviteMonthlyLimit = 10;
  static const int inviteTotalDaysLimit = 30;
  static const int historyLimit = 120;

  final AppSettingsController settings;

  @override
  int get balance => settings.getPref<int>(balanceKey, 0);

  @override
  bool get isMock => true;

  /// DEV-only clock override so every streak, cooldown and invite state is
  /// testable without waiting. The real server time owns this later.
  DateTime get _now {
    final String raw = settings.getPref<String>(clockKey, '');
    if (raw.isEmpty) return DateTime.now();
    return DateTime.tryParse(raw) ?? DateTime.now();
  }

  String _dateKey(DateTime value) {
    final String month = value.month.toString().padLeft(2, '0');
    final String day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  String _monthKey(DateTime value) {
    final String month = value.month.toString().padLeft(2, '0');
    return '${value.year}-$month';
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
    return until != null && until.isAfter(_now);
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
    final DateTime now = _now;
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

  @override
  DailyRewardStatus get dailyReward {
    final DateTime now = _now;
    final String last = settings.getPref<String>(dailyLastKey, '');
    final int stored =
        settings.getPref<int>(dailyDayKey, 0).clamp(0, 7).toInt();
    final String today = _dateKey(now);
    final String yesterday = _dateKey(now.subtract(const Duration(days: 1)));
    final bool claimed = last == today;
    int day;
    if (claimed) {
      day = stored.clamp(1, streakLength).toInt();
    } else if (last == yesterday) {
      day = (stored % streakLength) + 1;
    } else {
      day = 1;
    }
    final int bonus = day == streakLength ? dailyBonus : 0;
    return DailyRewardStatus(
      available: true,
      claimedToday: claimed,
      day: day,
      amount: dailyBase + bonus,
      bonus: bonus,
      lastClaim: DateTime.tryParse(last),
    );
  }

  @override
  RewardClaim claimDailyReward() {
    final DailyRewardStatus status = dailyReward;
    if (status.claimedToday) {
      return const RewardClaim.failed(
        'Daily reward already claimed. Come back tomorrow.',
      );
    }
    final DateTime now = _now;
    _setBalance(balance + status.amount);
    settings.setPrefString(dailyLastKey, _dateKey(now));
    settings.setPrefInt(dailyDayKey, status.day);
    _log(
      title: status.bonus > 0
          ? 'Daily reward · 7-day bonus'
          : 'Daily reward · day ${status.day}',
      detail: status.bonus > 0
          ? '$dailyBase tokens + $dailyBonus bonus'
          : '$dailyBase tokens',
      kind: TokenEntryKind.daily,
      delta: status.amount,
    );
    return RewardClaim(
      ok: true,
      amount: status.amount,
      unit: 'tokens',
      message: status.bonus > 0
          ? 'Day 7 bonus · +${status.amount} tokens'
          : 'Daily reward · +${status.amount} tokens',
    );
  }

  @override
  AdRewardStatus get adReward {
    final DateTime now = _now;
    final String today = _dateKey(now);
    final String day = settings.getPref<String>(adsDayKey, '');
    final int count = day == today
        ? settings.getPref<int>(adsCountKey, 0).clamp(0, adDailyLimit).toInt()
        : 0;
    final DateTime? lastAt =
        DateTime.tryParse(settings.getPref<String>(adsLastKey, ''));
    Duration remaining = Duration.zero;
    if (lastAt != null) {
      final DateTime until = lastAt.add(adCooldown);
      if (until.isAfter(now)) remaining = until.difference(now);
    }
    return AdRewardStatus(
      available: true,
      adsToday: count,
      dailyLimit: adDailyLimit,
      cooldownRemaining: remaining,
      kidsMode: settings.profileKidsMode,
    );
  }

  @override
  RewardClaim claimAdReward() {
    if (settings.profileKidsMode) {
      return const RewardClaim.failed('Rewarded ads are off in Kids Mode.');
    }
    final AdRewardStatus status = adReward;
    if (status.capped) {
      return const RewardClaim.failed(
        'Daily ad limit reached. Come back tomorrow.',
      );
    }
    if (status.coolingDown) {
      final int seconds = status.cooldownRemaining.inSeconds + 1;
      return RewardClaim.failed('Ad cooldown · ${seconds}s left.');
    }
    final DateTime now = _now;
    final int next = status.adsToday + 1;
    _setBalance(balance + adTokens);
    settings.setPrefString(adsDayKey, _dateKey(now));
    settings.setPrefInt(adsCountKey, next);
    settings.setPrefString(adsLastKey, now.toIso8601String());
    _log(
      title: 'Rewarded ad',
      detail: 'Ad $next of $adDailyLimit · +$adTokens token',
      kind: TokenEntryKind.ad,
      delta: adTokens,
    );
    return RewardClaim(
      ok: true,
      amount: adTokens,
      unit: 'tokens',
      message: 'Rewarded ad · +$adTokens token',
    );
  }

  @override
  InviteRewardStatus get inviteReward {
    final DateTime now = _now;
    final String month = _monthKey(now);
    final String storedMonth = settings.getPref<String>(invitesMonthKey, '');
    final int count = storedMonth == month
        ? settings
            .getPref<int>(invitesCountKey, 0)
            .clamp(0, inviteMonthlyLimit)
            .toInt()
        : 0;
    final int days = settings
        .getPref<int>(invitesDaysKey, 0)
        .clamp(0, inviteTotalDaysLimit)
        .toInt();
    return InviteRewardStatus(
      available: true,
      thisMonth: count,
      monthlyLimit: inviteMonthlyLimit,
      premiumDays: days,
      premiumDaysLimit: inviteTotalDaysLimit,
      kidsMode: settings.profileKidsMode,
    );
  }

  @override
  RewardClaim claimInviteReward() {
    if (settings.profileKidsMode) {
      return const RewardClaim.failed('Invites are off in Kids Mode.');
    }
    final InviteRewardStatus status = inviteReward;
    if (status.capped) {
      return const RewardClaim.failed(
        'Invite limit reached. Premium days did not change.',
      );
    }
    final DateTime now = _now;
    final int next = status.thisMonth + 1;
    _extendPremium(1);
    settings.setPrefString(invitesMonthKey, _monthKey(now));
    settings.setPrefInt(invitesCountKey, next);
    settings.setPrefInt(invitesDaysKey, status.premiumDays + 1);
    _log(
      title: 'Invite Premium',
      detail: '1 day · invite $next of $inviteMonthlyLimit this month',
      kind: TokenEntryKind.invite,
      delta: 1,
    );
    return RewardClaim(
      ok: true,
      amount: 1,
      unit: 'days',
      message: 'Verified invite · 1 day of Premium added',
    );
  }

  void _extendPremium(int days) {
    final DateTime now = _now;
    final DateTime? until = premiumUntil;
    final DateTime base = until != null && until.isAfter(now) ? until : now;
    settings.setPrefString(
      premiumUntilKey,
      base.add(Duration(days: days)).toIso8601String(),
    );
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

  /// DEV-only clock jump used to exercise the streak and daily resets.
  void devAdvanceClock(Duration duration) {
    settings.setPrefString(
      clockKey,
      _now.add(duration).toIso8601String(),
    );
  }

  /// DEV-only cooldown clear used by the ad card.
  void devClearAdCooldown() {
    settings.setPrefString(
      adsLastKey,
      _now.subtract(adCooldown).toIso8601String(),
    );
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
    _extendPremium(days);
    return true;
  }

  /// DEV-only reset for repeatable device checks.
  void resetMock() {
    settings.resetPrefs(<String>[
      balanceKey,
      premiumUntilKey,
      historyKey,
      clockKey,
      dailyLastKey,
      dailyDayKey,
      adsDayKey,
      adsCountKey,
      adsLastKey,
      invitesMonthKey,
      invitesCountKey,
      invitesDaysKey,
      // CR-61 removes the legacy watch-earn counters.
      'tokens.earnedDay',
      'tokens.earnedToday',
    ]);
  }
}

/// Release-build ledger. It never invents a balance and never spends.
class ReadOnlyTokenService implements TokenService {
  const ReadOnlyTokenService();

  static const DailyRewardStatus _daily = DailyRewardStatus(
    available: false,
    claimedToday: false,
    day: 1,
    amount: 3,
    bonus: 0,
    lastClaim: null,
  );
  static const AdRewardStatus _ads = AdRewardStatus(
    available: false,
    adsToday: 0,
    dailyLimit: 5,
    cooldownRemaining: Duration.zero,
    kidsMode: false,
  );
  static const InviteRewardStatus _invites = InviteRewardStatus(
    available: false,
    thisMonth: 0,
    monthlyLimit: 10,
    premiumDays: 0,
    premiumDaysLimit: 30,
    kidsMode: false,
  );

  @override
  int get balance => 0;

  @override
  bool get isMock => false;

  @override
  DateTime? get premiumUntil => null;

  @override
  bool get premiumActive => false;

  @override
  List<TokenLedgerEntry> get history => const <TokenLedgerEntry>[];

  @override
  DailyRewardStatus get dailyReward => _daily;

  @override
  AdRewardStatus get adReward => _ads;

  @override
  InviteRewardStatus get inviteReward => _invites;

  @override
  RewardClaim claimDailyReward() =>
      const RewardClaim.failed('Daily rewards start with accounts.');

  @override
  RewardClaim claimAdReward() =>
      const RewardClaim.failed('Rewarded ads start with accounts.');

  @override
  RewardClaim claimInviteReward() =>
      const RewardClaim.failed('Invites start with accounts.');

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
