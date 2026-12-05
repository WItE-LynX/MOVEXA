import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/tokens/token_service.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../../core/ui/state_views.dart';
import '../senpai/senpai_screen.dart';

/// S74 - Tokens & Premium (CR-44, CR-61).
///
/// Debug and profile builds use a local mock ledger with a dev tool. Release
/// builds are read-only: the balance is zero, the cards say "coming with
/// accounts" and nothing can be claimed. No purchase, ad SDK or real-money
/// Premium exists in this build.
class TokensPremiumScreen extends StatefulWidget {
  const TokensPremiumScreen({
    super.key,
    this.isTab = false,
    this.tokenService,
  });

  /// True when this screen is the Tokens dock tab.
  final bool isTab;

  /// CR-61 test seam. Production resolves the build authority from settings.
  final TokenService? tokenService;

  @override
  State<TokensPremiumScreen> createState() => _TokensPremiumScreenState();
}

enum _TokenTab { overview, history }

class _TokensPremiumScreenState extends State<TokensPremiumScreen> {
  _TokenTab _tab = _TokenTab.overview;
  Timer? _cooldownTicker;

  TokenService _service(AppSettingsController settings) =>
      widget.tokenService ?? createTokenService(settings);

  void _showMessage(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openCompanions() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'SenpaiScreen'),
        builder: (_) => const SenpaiScreen(),
      ),
    );
  }

  void _redeem(
    AppSettingsController settings,
    TokenService service,
    int tokens,
    int days,
  ) {
    if (!service.isMock) {
      _showMessage('Token redemption starts with accounts.');
      return;
    }
    final bool ok = service.redeemPremium(tokens: tokens, days: days);
    if (!ok) {
      _showMessage('Not enough tokens for this pass.');
      return;
    }
    _showMessage(
      '$days days of Premium unlocked · ${service.balance} tokens left.',
    );
    setState(() {});
  }

  void _claimDaily(TokenService service) {
    final RewardClaim claim = service.claimDailyReward();
    _showMessage(claim.message);
    setState(() {});
  }

  void _claimAd(TokenService service) {
    final RewardClaim claim = service.claimAdReward();
    _showMessage(claim.message);
    if (claim.ok) _startCooldownTicker();
    setState(() {});
  }

  void _claimInvite(TokenService service) {
    final RewardClaim claim = service.claimInviteReward();
    _showMessage(claim.message);
    setState(() {});
  }

  Future<void> _copyInvite(AppSettingsController settings) async {
    final String link = 'movexa://invite/${settings.activeProfileId}';
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    _showMessage('Local invite link copied: $link');
  }

  void _startCooldownTicker() {
    if (_cooldownTicker != null) return;
    _cooldownTicker = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final AppSettingsController settings = AppSettingsScope.of(context);
      final TokenService service = _service(settings);
      if (!service.adReward.coolingDown) {
        timer.cancel();
        _cooldownTicker = null;
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _cooldownTicker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final TokenService service = _service(settings);
    final MockTokenService? mock = service is MockTokenService ? service : null;
    final bool kidsMode = settings.profileKidsMode;

    if (mock != null &&
        service.adReward.coolingDown &&
        _cooldownTicker == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startCooldownTicker();
      });
    }

    return AppPageScaffold(
      key: const ValueKey<String>('tokens-premium-screen'),
      title: widget.isTab ? 'Tokens' : 'Tokens & Premium',
      body: ListView(
        key: const ValueKey<String>('tokens-scroll'),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x3,
          AppSpacing.pageInset,
          widget.isTab ? AppSizes.shellBottomInset : AppSpacing.x8,
        ),
        children: <Widget>[
          InfoBanner(
            message: service.isMock
                ? 'LOCAL MOCK — debug/profile only. The daily reward, demo ad '
                    'and verified invite are local simulations; there is no '
                    'server, ad SDK, purchase or real-money Premium.'
                : 'Read-only. Daily rewards, ads, invites, earning and '
                    'redemption start with accounts; this release build has no '
                    'token server, purchase or wallet.',
          ),
          const SizedBox(height: AppSpacing.x3),
          SettingsSegmented<_TokenTab>(
            key: const ValueKey<String>('tokens-tabs'),
            options: const <SettingsSegmentedOption<_TokenTab>>[
              SettingsSegmentedOption<_TokenTab>(
                  _TokenTab.overview, 'Overview'),
              SettingsSegmentedOption<_TokenTab>(_TokenTab.history, 'History'),
            ],
            value: _tab,
            onChanged: (_TokenTab value) => setState(() => _tab = value),
          ),
          const SizedBox(height: AppSpacing.x4),
          AnimatedSwitcher(
            duration:
                settings.motionDisabled ? Duration.zero : AppDurations.normal,
            switchInCurve: AppCurves.standard,
            switchOutCurve: AppCurves.standard,
            transitionBuilder: (Widget child, Animation<double> animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.02),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: Column(
              key: ValueKey<_TokenTab>(_tab),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _tab == _TokenTab.history
                  ? _history(service, palette)
                  : <Widget>[
                      _BalanceCard(service: service),
                      const SizedBox(height: AppSpacing.x3),
                      _DailyRewardCard(
                        service: service,
                        onClaim:
                            service.isMock ? () => _claimDaily(service) : null,
                      ),
                      if (!kidsMode) ...<Widget>[
                        const SizedBox(height: AppSpacing.x3),
                        _AdRewardCard(
                          service: service,
                          onClaim:
                              service.isMock ? () => _claimAd(service) : null,
                        ),
                        const SizedBox(height: AppSpacing.x3),
                        _InviteCard(
                          service: service,
                          onCopy: service.isMock
                              ? () => _copyInvite(settings)
                              : null,
                          onSimulate:
                              mock == null ? null : () => _claimInvite(service),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.x3),
                      _PremiumCard(
                        service: service,
                        onRedeem: service.isMock
                            ? () => _redeem(settings, service, 169, 7)
                            : null,
                        onRedeemLong: service.isMock
                            ? () => _redeem(settings, service, 549, 30)
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      SettingsCard(
                        children: <Widget>[
                          SettingsTile(
                            key: const ValueKey<String>('tokens-companions'),
                            icon: Icons.auto_awesome_outlined,
                            title: 'Companions',
                            subtitle:
                                '${_unlockedCompanions(settings)} unlocked · '
                                'open the Senpai gallery',
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: _openCompanions,
                          ),
                          SettingsTile(
                            key: const ValueKey<String>('tokens-how'),
                            icon: Icons.info_outline_rounded,
                            title: 'How earning works',
                            subtitle:
                                'Daily reward, demo ads and verified invites',
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => _showHowEarning(context),
                          ),
                        ],
                      ),
                      if (mock != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.x4),
                        const SettingsSectionLabel(
                          'Dev tools',
                          icon: Icons.science_outlined,
                        ),
                        SettingsCard(
                          children: <Widget>[
                            SettingsTile(
                              key: const ValueKey<String>('tokens-dev-grant'),
                              icon: Icons.add_circle_outline_rounded,
                              title: 'Grant 300 tokens',
                              subtitle:
                                  'Mock ledger only · local debug/profile',
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () {
                                final int next = mock.grant(300);
                                _showMessage(
                                    'Granted 300 tokens · balance $next.');
                                setState(() {});
                              },
                            ),
                            SettingsTile(
                              key:
                                  const ValueKey<String>('tokens-dev-next-day'),
                              icon: Icons.calendar_month_outlined,
                              title: 'Advance mock clock one day',
                              subtitle:
                                  'Tests the daily streak, missed day and ad reset',
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () {
                                mock.devAdvanceClock(const Duration(days: 1));
                                _showMessage('Mock clock advanced one day.');
                                setState(() {});
                              },
                            ),
                            SettingsTile(
                              key: const ValueKey<String>(
                                  'tokens-dev-clear-cooldown'),
                              icon: Icons.timer_off_outlined,
                              title: 'Clear ad cooldown',
                              subtitle:
                                  'Makes the next demo ad claimable immediately',
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () {
                                mock.devClearAdCooldown();
                                _showMessage('Ad cooldown cleared.');
                                setState(() {});
                              },
                            ),
                            SettingsTile(
                              key: const ValueKey<String>('tokens-dev-reset'),
                              icon: Icons.restart_alt_rounded,
                              title: 'Reset mock ledger',
                              subtitle:
                                  'Clears balance, streak, ads, invites and history',
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () {
                                mock.resetMock();
                                _showMessage('Mock ledger reset.');
                                setState(() {});
                              },
                            ),
                          ],
                        ),
                      ],
                    ],
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
          Text(
            service.isMock
                ? 'Local mock only. Unlocks, streaks and Premium never leave '
                    'this device, and no payment surface exists.'
                : 'The real ledger is server-authoritative when accounts '
                    'arrive. This build never invents a balance.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ],
      ),
    );
  }

  List<Widget> _history(TokenService service, AppPalette palette) {
    final List<TokenLedgerEntry> rows = service.history;
    if (rows.isEmpty) {
      return <Widget>[
        AppEmptyView(
          key: const ValueKey<String>('tokens-history-empty'),
          icon: Icons.receipt_long_outlined,
          title: 'No token history',
          message: service.isMock
              ? 'Claim the daily reward or a demo ad from the overview to '
                  'start the local ledger.'
              : 'Earning starts with accounts. Release builds have no local '
                  'ledger.',
        ),
      ];
    }
    return <Widget>[
      SettingsSectionLabel(
        'History · ${rows.length} rows',
        icon: Icons.receipt_long_outlined,
      ),
      SettingsCard(
        children: <Widget>[
          for (final TokenLedgerEntry entry in rows.take(30))
            SettingsTile(
              key: ValueKey<String>('token-ledger-${entry.id}'),
              icon: switch (entry.kind) {
                TokenEntryKind.earned => Icons.redeem_outlined,
                TokenEntryKind.spent => Icons.remove_circle_outline_rounded,
                TokenEntryKind.granted => Icons.science_outlined,
                TokenEntryKind.daily => Icons.calendar_today_outlined,
                TokenEntryKind.ad => Icons.smart_display_outlined,
                TokenEntryKind.invite => Icons.card_giftcard_outlined,
              },
              title: entry.title,
              subtitle: '${entry.detail} · ${_stamp(entry.at)}',
              trailing: Text(
                '${entry.delta > 0 ? '+' : ''}${entry.delta}',
                style: AppText.rowTitle.copyWith(
                  color: entry.delta >= 0
                      ? palette.success
                      : palette.textSecondary,
                ),
              ),
            ),
        ],
      ),
    ];
  }

  void _showHowEarning(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('How earning works'),
        content: const SingleChildScrollView(
          child: Text(
            'Token Economy V2 rules:\n\n'
            '· Daily reward: 3 tokens on the first claim each day\n'
            '· Day 7 of a streak adds a +7 bonus\n'
            '· A missed day resets the streak to day 1\n'
            '· Rewarded ad: 1 token per completed ad, up to 5 a day\n'
            '· A short cooldown sits between demo ads; Kids Mode has no ads\n'
            '· Invite: 1 day of Premium per verified brand-new friend\n'
            '· Invite limits: 10 friends a month and 30 Premium days total\n'
            '· Redeem: 169 tokens = 7 days, 549 tokens = 30 days\n'
            '· Premium days stack from max(now, current expiry)\n\n'
            'These are local config values in this build. The server owns '
            'them later; no watch time earns tokens.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  int _unlockedCompanions(AppSettingsController settings) {
    final String raw = settings.getPref<String>('companion.unlocked', '');
    final int paid = raw
        .split(',')
        .map((String id) => id.trim())
        .where((String id) => id.isNotEmpty)
        .length;
    return paid + 1;
  }

  String _stamp(DateTime value) {
    final String day = value.day.toString().padLeft(2, '0');
    final String month = value.month.toString().padLeft(2, '0');
    final String hour = value.hour.toString().padLeft(2, '0');
    final String minute = value.minute.toString().padLeft(2, '0');
    return '$day/$month $hour:$minute';
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.service});

  final TokenService service;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppShapes shapes = AppShapes.of(context);
    return Container(
      key: const ValueKey<String>('tokens-balance'),
      padding: const EdgeInsets.all(AppSpacing.x5),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius:
            BorderRadius.circular(AppRadius.card * shapes.radiusScale),
        border: Border.all(color: palette.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text('Token balance', style: AppText.rowSubtitle),
              ),
              StatusPill(
                key: const ValueKey<String>('tokens-mode-chip'),
                label: service.isMock ? 'Mock' : 'Read-only',
                configured: service.isMock,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text('${service.balance}', style: AppText.largeTitle),
              const SizedBox(width: AppSpacing.x2),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('tokens', style: AppText.body),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x1),
          Text(
            service.isMock
                ? 'Local mock ledger. The server owns this number later.'
                : 'Read-only. The balance arrives with accounts.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _DailyRewardCard extends StatelessWidget {
  const _DailyRewardCard({required this.service, required this.onClaim});

  final TokenService service;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final DailyRewardStatus status = service.dailyReward;
    final bool available = status.available;
    final bool claimable = available && !status.claimedToday && onClaim != null;
    final String buttonLabel;
    if (!available) {
      buttonLabel = 'Coming with accounts';
    } else if (status.claimedToday) {
      buttonLabel = 'Claimed today';
    } else {
      buttonLabel = 'Claim ${status.amount} tokens';
    }
    final String detail;
    if (!available) {
      detail = 'Daily rewards start with accounts.';
    } else if (status.claimedToday) {
      detail = 'Day ${status.day} of 7 · come back tomorrow';
    } else if (status.bonus > 0) {
      detail = 'Day 7 · ${status.amount} tokens including the +7 bonus';
    } else {
      detail = 'Day ${status.day} of 7 · ready to claim';
    }
    return _EconomyCard(
      cardKey: const ValueKey<String>('tokens-daily-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.calendar_month_outlined, color: palette.accent),
              const SizedBox(width: AppSpacing.x2),
              Expanded(child: Text('Daily reward', style: AppText.rowTitle)),
              if (available && status.claimedToday)
                const StatusPill(
                  key: ValueKey<String>('tokens-daily-claimed'),
                  label: 'Claimed',
                  configured: true,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            '3 tokens a day · day 7 adds +7 · a missed day resets the streak.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
          const SizedBox(height: AppSpacing.x4),
          _StreakRow(
            day: status.day,
            claimed: status.claimedToday,
            available: available,
          ),
          const SizedBox(height: AppSpacing.x3),
          Text(detail, style: AppText.body),
          const SizedBox(height: AppSpacing.x3),
          FilledButton(
            key: const ValueKey<String>('tokens-daily-claim'),
            onPressed: claimable ? onClaim : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, AppSizes.detailAction),
            ),
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}

class _StreakRow extends StatelessWidget {
  const _StreakRow({
    required this.day,
    required this.claimed,
    required this.available,
  });

  final int day;
  final bool claimed;
  final bool available;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Row(
      children: <Widget>[
        for (int index = 1; index <= 7; index++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: index == 7 ? 0 : AppSpacing.x1),
              child: Column(
                children: <Widget>[
                  Container(
                    key: ValueKey<String>('tokens-daily-day-$index'),
                    height: 30,
                    width: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: claimed && index <= day
                          ? palette.accent
                          : !claimed && index < day
                              ? palette.accent
                              : index == day && available
                                  ? palette.accent.withValues(alpha: 0.18)
                                  : palette.surface2,
                      border: Border.all(
                        color: index == day && available
                            ? palette.accent
                            : palette.divider,
                      ),
                    ),
                    child: Center(
                      child: claimed && index <= day || !claimed && index < day
                          ? Icon(
                              Icons.check_rounded,
                              size: AppSizes.iconSmall,
                              color: palette.onAccent,
                            )
                          : Text(
                              '$index',
                              style: AppText.caption.copyWith(
                                color: index == day && available
                                    ? palette.accent
                                    : palette.textTertiary,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    index == 7 ? '+7' : '',
                    style: AppText.caption.copyWith(
                      color: palette.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _AdRewardCard extends StatelessWidget {
  const _AdRewardCard({required this.service, required this.onClaim});

  final TokenService service;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AdRewardStatus status = service.adReward;
    final bool available = status.available;
    final bool claimable = status.claimable && onClaim != null;
    final String buttonLabel;
    if (!available) {
      buttonLabel = 'Coming with accounts';
    } else if (status.capped) {
      buttonLabel = 'Daily limit reached';
    } else if (status.coolingDown) {
      buttonLabel = 'Cooling down · ${status.cooldownRemaining.inSeconds + 1}s';
    } else {
      buttonLabel = 'Watch demo ad · +1';
    }
    final String detail;
    if (!available) {
      detail = 'Rewarded ads start with accounts.';
    } else {
      detail = status.capped
          ? 'All ${status.dailyLimit} ads used today · resets tomorrow'
          : '${status.adsToday} of ${status.dailyLimit} ads used today · '
              '1 token each';
    }
    return _EconomyCard(
      cardKey: const ValueKey<String>('tokens-ad-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.smart_display_outlined, color: palette.accent),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: Text(
                  'Watch an ad, get 1 token',
                  style: AppText.rowTitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            'No ad SDK in this build. The debug/profile button simulates a '
            'completed ad; the server will verify real completions later.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
          const SizedBox(height: AppSpacing.x3),
          Row(
            children: <Widget>[
              for (int index = 0; index < status.dailyLimit; index++)
                Expanded(
                  child: Container(
                    height: AppSpacing.x1,
                    margin: EdgeInsets.only(
                      right: index == status.dailyLimit - 1 ? 0 : AppSpacing.x1,
                    ),
                    decoration: BoxDecoration(
                      color: index < status.adsToday
                          ? palette.accent
                          : palette.surface2,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            detail,
            key: const ValueKey<String>('tokens-ad-count'),
            style: AppText.body,
          ),
          const SizedBox(height: AppSpacing.x3),
          FilledButton.tonal(
            key: const ValueKey<String>('tokens-ad-claim'),
            onPressed: claimable ? onClaim : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, AppSizes.detailAction),
            ),
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.service,
    required this.onCopy,
    required this.onSimulate,
  });

  final TokenService service;
  final VoidCallback? onCopy;
  final VoidCallback? onSimulate;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final InviteRewardStatus status = service.inviteReward;
    final bool available = status.available;
    return _EconomyCard(
      cardKey: const ValueKey<String>('tokens-invite-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.card_giftcard_outlined, color: palette.accent),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: Text(
                  'Invite friends, get free Premium',
                  style: AppText.rowTitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            '1 day per verified new friend · at most 10 a month and 30 days '
            'total. Days stack on top of the current expiry.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
          const SizedBox(height: AppSpacing.x3),
          if (!available)
            Text('Invite rewards coming with accounts.', style: AppText.body)
          else ...<Widget>[
            Text(
              '${status.thisMonth} of ${status.monthlyLimit} this month · '
              '${status.premiumDays} of ${status.premiumDaysLimit} days '
              'earned',
              key: const ValueKey<String>('tokens-invite-count'),
              style: AppText.body,
            ),
            const SizedBox(height: AppSpacing.x2),
            Wrap(
              spacing: AppSpacing.x2,
              runSpacing: AppSpacing.x2,
              children: <Widget>[
                OutlinedButton.icon(
                  key: const ValueKey<String>('tokens-invite-copy'),
                  onPressed: onCopy,
                  icon: const Icon(Icons.link_rounded, size: 18),
                  label: const Text('Copy invite link'),
                ),
                if (onSimulate != null)
                  TextButton.icon(
                    key: const ValueKey<String>('tokens-invite-simulate'),
                    onPressed: onSimulate,
                    icon: const Icon(Icons.verified_outlined, size: 18),
                    label: const Text('Simulate verified invite (DEV)'),
                  ),
              ],
            ),
          ],
          if (!available) ...<Widget>[
            const SizedBox(height: AppSpacing.x2),
            Text(
              'The server will verify a brand-new account and device before '
              'any Premium day is granted.',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}

class _EconomyCard extends StatelessWidget {
  const _EconomyCard({required this.child, this.cardKey});

  final Widget child;
  final Key? cardKey;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppShapes shapes = AppShapes.of(context);
    return Container(
      key: cardKey,
      padding: const EdgeInsets.all(AppSpacing.x5),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius:
            BorderRadius.circular(AppRadius.card * shapes.radiusScale),
        border: Border.all(color: palette.divider),
      ),
      child: child,
    );
  }
}

class _PremiumCard extends StatelessWidget {
  const _PremiumCard({
    required this.service,
    required this.onRedeem,
    required this.onRedeemLong,
  });

  final TokenService service;
  final VoidCallback? onRedeem;
  final VoidCallback? onRedeemLong;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppShapes shapes = AppShapes.of(context);
    final DateTime? until = service.premiumUntil;
    final bool active = service.premiumActive;
    final String state = active
        ? 'Premium active until ${_dateLabel(until!)}'
        : until != null
            ? 'Expired on ${_dateLabel(until)}'
            : service.isMock
                ? 'No active Premium'
                : 'Premium starts with accounts';
    return Container(
      key: const ValueKey<String>('tokens-premium-card'),
      padding: const EdgeInsets.all(AppSpacing.x5),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius:
            BorderRadius.circular(AppRadius.card * shapes.radiusScale),
        border: Border.all(color: palette.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.workspace_premium_outlined, color: palette.accent),
              const SizedBox(width: AppSpacing.x2),
              Expanded(child: Text('Premium', style: AppText.rowTitle)),
              if (active)
                const StatusPill(
                  key: ValueKey<String>('tokens-premium-badge'),
                  label: 'Active',
                  configured: true,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(state, style: AppText.body),
          const SizedBox(height: AppSpacing.x3),
          Row(
            children: <Widget>[
              Expanded(
                child: _RedeemButton(
                  keyName: 'tokens-redeem',
                  tokens: 169,
                  days: 7,
                  balance: service.balance,
                  enabled: onRedeem != null,
                  onPressed: onRedeem,
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: _RedeemButton(
                  keyName: 'tokens-redeem-long',
                  tokens: 549,
                  days: 30,
                  balance: service.balance,
                  enabled: onRedeemLong != null,
                  onPressed: onRedeemLong,
                ),
              ),
            ],
          ),
          if (!service.isMock) ...<Widget>[
            const SizedBox(height: AppSpacing.x2),
            Text(
              'Unlock with tokens, coming with accounts.',
              style: AppText.caption.copyWith(color: palette.accent),
            ),
          ],
        ],
      ),
    );
  }

  String _dateLabel(DateTime value) {
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }
}

class _RedeemButton extends StatelessWidget {
  const _RedeemButton({
    required this.keyName,
    required this.tokens,
    required this.days,
    required this.balance,
    required this.enabled,
    required this.onPressed,
  });

  final String keyName;
  final int tokens;
  final int days;
  final int balance;
  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final int missing = (tokens - balance).clamp(0, tokens);
    return OutlinedButton(
      key: ValueKey<String>(keyName),
      onPressed: enabled && balance >= tokens ? onPressed : null,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x2,
          vertical: AppSpacing.x3,
        ),
        alignment: Alignment.centerLeft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text('$tokens tokens', style: AppText.rowLabel),
          const SizedBox(height: 2),
          Text('$days days', style: AppText.caption),
          if (enabled && missing > 0)
            Text(
              '$missing more',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
        ],
      ),
    );
  }
}
