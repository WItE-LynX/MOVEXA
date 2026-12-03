import 'package:flutter/material.dart';

import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/tokens/token_service.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../../core/ui/state_views.dart';
import '../senpai/senpai_screen.dart';

/// S74 - Tokens & Premium (CR-44).
///
/// Debug and profile builds use a local mock ledger with a dev tool. Release
/// builds are read-only: the balance is zero, history is empty and earning or
/// redemption waits for accounts. No purchase, currency or real-money Premium
/// exists in this build.
class TokensPremiumScreen extends StatefulWidget {
  const TokensPremiumScreen({super.key, this.isTab = false});

  /// True when this screen is the Tokens dock tab.
  final bool isTab;

  @override
  State<TokensPremiumScreen> createState() => _TokensPremiumScreenState();
}

enum _TokenTab { overview, history }

class _TokensPremiumScreenState extends State<TokensPremiumScreen> {
  _TokenTab _tab = _TokenTab.overview;

  TokenService _service(AppSettingsController settings) =>
      createTokenService(settings);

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
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final TokenService service = _service(settings);
    final MockTokenService? mock =
        service is MockTokenService ? service : null;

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
                ? 'LOCAL MOCK — debug/profile only. Tokens are granted by a '
                    'dev tool or simulated from watch time; there is no server, '
                    'purchase or real-money Premium.'
                : 'Read-only. Earning and redemption start with accounts; this '
                    'release build has no token server, purchase or wallet.',
          ),
          const SizedBox(height: AppSpacing.x3),
          SettingsSegmented<_TokenTab>(
            key: const ValueKey<String>('tokens-tabs'),
            options: const <SettingsSegmentedOption<_TokenTab>>[
              SettingsSegmentedOption<_TokenTab>(_TokenTab.overview, 'Overview'),
              SettingsSegmentedOption<_TokenTab>(_TokenTab.history, 'History'),
            ],
            value: _tab,
            onChanged: (_TokenTab value) => setState(() => _tab = value),
          ),
          const SizedBox(height: AppSpacing.x4),
          if (_tab == _TokenTab.history)
            ..._history(service, palette)
          else ...<Widget>[
            _BalanceCard(service: service),
            const SizedBox(height: AppSpacing.x3),
            _EarnCard(service: service),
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
                  subtitle: '${_unlockedCompanions(settings)} unlocked · '
                      'open the Senpai gallery',
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _openCompanions,
                ),
                SettingsTile(
                  key: const ValueKey<String>('tokens-how'),
                  icon: Icons.info_outline_rounded,
                  title: 'How earning works',
                  subtitle: '30 min = 3 · 1 hour = 7 · 2 hours = 15 · cap 15',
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
                    subtitle: 'Mock ledger only · local debug/profile',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      final int next = mock.grant(300);
                      _showMessage('Granted 300 tokens · balance $next.');
                    },
                  ),
                  SettingsTile(
                    key: const ValueKey<String>('tokens-dev-watch-30'),
                    icon: Icons.ondemand_video_outlined,
                    title: 'Simulate 30 min watched',
                    subtitle: 'Credits 3 tokens through the CR-44 formula',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      final int credit = mock.simulateWatch(30);
                      _showMessage(
                        credit > 0
                            ? 'Credited $credit tokens for 30 minutes.'
                            : 'Daily cap reached · no tokens credited.',
                      );
                    },
                  ),
                  SettingsTile(
                    key: const ValueKey<String>('tokens-dev-watch-120'),
                    icon: Icons.movie_outlined,
                    title: 'Simulate 2 hours watched',
                    subtitle: 'Credits up to 15 tokens through the formula',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      final int credit = mock.simulateWatch(120);
                      _showMessage(
                        credit > 0
                            ? 'Credited $credit tokens for 2 hours.'
                            : 'Daily cap reached · no tokens credited.',
                      );
                    },
                  ),
                  SettingsTile(
                    key: const ValueKey<String>('tokens-dev-reset'),
                    icon: Icons.restart_alt_rounded,
                    title: 'Reset mock ledger',
                    subtitle: 'Clears balance, history and Premium until',
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      mock.resetMock();
                      _showMessage('Mock ledger reset.');
                    },
                  ),
                ],
              ),
            ],
          ],
          const SizedBox(height: AppSpacing.x4),
          Text(
            service.isMock
                ? 'Local mock only. Unlocks and Premium never leave this '
                    'device, and no payment surface exists.'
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
              ? 'Grant or simulate tokens from the overview dev tools.'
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
                TokenEntryKind.earned => Icons.play_circle_outline_rounded,
                TokenEntryKind.spent => Icons.remove_circle_outline_rounded,
                TokenEntryKind.granted => Icons.science_outlined,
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
            'Rules for the later server ledger:\n\n'
            '· 30 minutes watched = 3 tokens\n'
            '· 1 hour = 7 tokens\n'
            '· 2 hours = 15 tokens\n'
            '· Formula: floor((2 × minutes − 15) / 15)\n'
            '· A video must be completed before credit\n'
            '· Daily cap: 15 tokens\n\n'
            'The debug/profile dev tool simulates this formula locally. '
            'Release builds never credit watching without an account.',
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
              Text('Token balance', style: AppText.rowSubtitle),
              const Spacer(),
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

class _EarnCard extends StatelessWidget {
  const _EarnCard({required this.service});

  final TokenService service;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppShapes shapes = AppShapes.of(context);
    final double progress = service.dailyCap == 0
        ? 0
        : (service.earnedToday / service.dailyCap).clamp(0.0, 1.0);
    return Container(
      key: const ValueKey<String>('tokens-earn'),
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
              Text('Today', style: AppText.rowTitle),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Text(
                  '${service.earnedToday} / ${service.dailyCap} tokens',
                  textAlign: TextAlign.end,
                  style: AppText.rowTitle.copyWith(color: palette.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: palette.surface2,
              color: palette.accent,
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x1,
            children: const <Widget>[
              _RuleChip('30 min', '3'),
              _RuleChip('1 hour', '7'),
              _RuleChip('2 hours', '15'),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            'Video completion needed · formula floor((2 × minutes − 15) / 15) '
            '· daily cap ${service.dailyCap}.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _RuleChip extends StatelessWidget {
  const _RuleChip(this.duration, this.tokens);

  final String duration;
  final String tokens;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x2,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: palette.divider),
      ),
      child: Text(
        '$duration → $tokens',
        style: AppText.caption.copyWith(color: palette.textSecondary),
      ),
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
