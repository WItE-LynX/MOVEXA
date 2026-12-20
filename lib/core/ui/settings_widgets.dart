import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_dialog.dart';
import 'app_sheet.dart';
import 'page_scaffold.dart';
import 'press_scale.dart';

class SettingsSectionLabel extends StatelessWidget {
  const SettingsSectionLabel(this.label, {super.key, this.icon});

  final String label;

  /// CR-34: Settings section headers carry a small icon so a long list can be
  /// scanned without reading every row. Other pages keep the text-only header.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x1,
        AppSpacing.x3,
        AppSpacing.x1,
        AppSpacing.x2,
      ),
      child: Row(
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 15, color: palette.textTertiary),
            const SizedBox(width: AppSpacing.x2),
          ],
          Flexible(
            child: Text(
              label.toUpperCase(),
              overflow: TextOverflow.ellipsis,
              style: AppText.overline.copyWith(
                color: palette.textTertiary,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsCard extends StatelessWidget {
  const SettingsCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppShapes shapes = AppShapes.of(context);
    final List<Widget> rows = <Widget>[];
    for (int index = 0; index < children.length; index++) {
      if (index > 0) {
        rows.add(
          const Divider(
            height: 1,
            thickness: 1,
            indent: 66,
            endIndent: 20,
          ),
        );
      }
      rows.add(children[index]);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.x4),
      color: palette.surface,
      surfaceTintColor: AppColors.transparent,
      elevation: shapes.surfaceStyle == SurfaceStyle.elevated ||
              shapes.cardStyle == CardStyle.elevated
          ? 4
          : 0,
      shadowColor: palette.shadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          AppRadius.card * shapes.radiusScale,
        ),
        side: BorderSide(
          color: shapes.cardStyle == CardStyle.outlined
              ? palette.divider
              : shapes.surfaceStyle == SurfaceStyle.glass
                  ? palette.textPrimary.withValues(
                      alpha: palette.isLight ? 0.06 : 0.08,
                    )
                  : AppColors.transparent,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: rows),
    );
  }
}

class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    this.icon,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.scaleTitleDown = false,
  });

  final IconData? icon;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Shrinks a long title slightly instead of truncating it on narrow phones.
  final bool scaleTitleDown;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Widget? leadingWidget = leading ??
        (icon == null
            ? null
            : Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Icon(icon, size: 19, color: palette.accent),
              ));

    final Widget? trailingWidget = trailing ??
        (onTap == null
            ? null
            : Icon(
                Icons.chevron_right_rounded,
                size: 24,
                color: palette.textTertiary,
              ));

    // CR-34: a custom row instead of ListTile. ListTile lets a wide status
    // pill squeeze the title column to a few pixels on narrow phones, which
    // wraps the title one character per line and makes the page metres tall.
    // The trailing widget is width-capped and the text column takes the rest.
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x5,
          vertical: AppSpacing.x3,
        ),
        child: Row(
          children: <Widget>[
            if (leadingWidget != null) ...<Widget>[
              leadingWidget,
              const SizedBox(width: AppSpacing.x4),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (scaleTitleDown)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        title,
                        maxLines: 1,
                        style: AppText.rowTitle,
                      ),
                    )
                  else
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.rowTitle,
                    ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.rowSubtitle,
                      ),
                    ),
                ],
              ),
            ),
            if (trailingWidget != null) ...<Widget>[
              const SizedBox(width: AppSpacing.x3),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 132),
                child: trailingWidget,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SettingsTrailing extends StatelessWidget {
  const SettingsTrailing({
    super.key,
    required this.child,
    this.chevron = true,
  });

  final Widget child;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Flexible(child: child),
        if (chevron) ...<Widget>[
          const SizedBox(width: AppSpacing.x2),
          Icon(
            Icons.chevron_right_rounded,
            size: 24,
            color: palette.textTertiary,
          ),
        ],
      ],
    );
  }
}

class SettingsSwitchTile extends StatelessWidget {
  const SettingsSwitchTile({
    super.key,
    this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return ListTile(
      onTap: () => onChanged(!value),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x5,
        vertical: AppSpacing.x1,
      ),
      leading: icon == null
          ? null
          : Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: palette.accent.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
              child: Icon(icon, size: 19, color: palette.accent),
            ),
      title: Text(
        title,
        style: AppText.rowTitle,
      ),
      subtitle: subtitle == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subtitle!,
                style: AppText.rowSubtitle,
              ),
            ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class SettingsStepperTile extends StatelessWidget {
  const SettingsStepperTile({
    super.key,
    this.icon,
    required this.title,
    this.subtitle,
    required this.valueLabel,
    required this.onDecrement,
    required this.onIncrement,
    this.decrementEnabled = true,
    this.incrementEnabled = true,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final String valueLabel;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final bool decrementEnabled;
  final bool incrementEnabled;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x5,
        AppSpacing.x3,
        AppSpacing.x2,
        AppSpacing.x3,
      ),
      child: Row(
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: palette.accent.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
              child: Icon(icon, size: 19, color: palette.accent),
            ),
            const SizedBox(width: AppSpacing.x4),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: AppText.rowTitle,
                ),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: AppText.rowSubtitle),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Decrease $title',
            onPressed: decrementEnabled ? onDecrement : null,
            style: IconButton.styleFrom(backgroundColor: palette.surface2),
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(
            width: 48,
            child: Text(
              valueLabel,
              textAlign: TextAlign.center,
              style: AppText.rowTitle,
            ),
          ),
          IconButton(
            tooltip: 'Increase $title',
            onPressed: incrementEnabled ? onIncrement : null,
            style: IconButton.styleFrom(backgroundColor: palette.surface2),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class SettingsSegmentedOption<T> {
  const SettingsSegmentedOption(this.value, this.label);

  final T value;
  final String label;
}

class SettingsSegmented<T> extends StatelessWidget {
  const SettingsSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<SettingsSegmentedOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppShapes shapes = AppShapes.of(context);
    return Container(
      height: 56,
      padding: const EdgeInsets.all(AppSpacing.x1),
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        children: <Widget>[
          for (final SettingsSegmentedOption<T> option in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: option.value == value,
                label: option.label,
                child: PressScale(
                  scale: 0.96,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(option.value),
                    child: AnimatedContainer(
                      duration: AppDurations.fast,
                      curve: Curves.easeOut,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: option.value == value
                          ? shapes.accentDecoration(
                              accent: palette.accent,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                            )
                          : BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                            ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x2,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          option.label,
                          style: AppText.rowSubtitle.copyWith(
                            fontWeight: FontWeight.w600,
                            color: option.value == value
                                ? palette.onAccent
                                : palette.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SettingsChoiceOption<T> {
  const SettingsChoiceOption({
    required this.value,
    required this.title,
    this.subtitle,
    this.icon,
  });

  final T value;
  final String title;
  final String? subtitle;
  final IconData? icon;
}

class SettingsChoiceList<T> extends StatelessWidget {
  const SettingsChoiceList({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<SettingsChoiceOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return RadioGroup<T>(
      groupValue: value,
      onChanged: (T? next) {
        if (next != null) onChanged(next);
      },
      child: Column(
        children: <Widget>[
          for (final SettingsChoiceOption<T> option in options)
            RadioListTile<T>(
              value: option.value,
              activeColor: palette.accent,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x5,
                vertical: 2,
              ),
              secondary: option.icon == null
                  ? null
                  : Icon(option.icon, color: palette.textSecondary),
              title: Text(
                option.title,
                style: AppText.rowTitle,
              ),
              subtitle: option.subtitle == null
                  ? null
                  : Text(option.subtitle!, style: AppText.rowSubtitle),
            ),
        ],
      ),
    );
  }
}

/// A single settings row that shows the current value and opens the shared
/// choice sheet. Used when a segmented control would need more than four
/// options and its labels would shrink below the type scale on a 360 dp phone.
class SettingsSelectTile<T> extends StatelessWidget {
  const SettingsSelectTile({
    super.key,
    this.icon,
    required this.title,
    this.subtitle,
    required this.options,
    required this.value,
    required this.onChanged,
    this.sheetTitle,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final List<SettingsChoiceOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;
  final String? sheetTitle;

  String get _currentLabel {
    for (final SettingsChoiceOption<T> option in options) {
      if (option.value == value) return option.title;
    }
    return 'Choose';
  }

  Future<void> _open(BuildContext context) async {
    final T? choice = await showAppSheet<T>(
      context,
      title: sheetTitle ?? title,
      child: SettingsChoiceList<T>(
        options: options,
        value: value,
        onChanged: (T next) => Navigator.of(context).pop(next),
      ),
    );
    if (choice != null && context.mounted) onChanged(choice);
  }

  @override
  Widget build(BuildContext context) {
    final String valueLine =
        subtitle == null ? _currentLabel : '$_currentLabel — $subtitle';
    return SettingsTile(
      icon: icon,
      title: title,
      subtitle: valueLine,
      onTap: () => _open(context),
    );
  }
}

class SettingsOrderItem {
  const SettingsOrderItem({
    required this.id,
    required this.title,
    this.subtitle,
    this.icon,
  });

  final String id;
  final String title;
  final String? subtitle;
  final IconData? icon;
}

/// Reorder/hide list used by S43, S44 and S46.
class SettingsOrderList extends StatelessWidget {
  const SettingsOrderList({
    super.key,
    required this.items,
    required this.hidden,
    required this.onToggle,
    required this.onMove,
    this.onReset,
  });

  final List<SettingsOrderItem> items;
  final Set<String> hidden;
  final bool Function(String id) onToggle;
  final void Function(int index, int delta) onMove;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Column(
      children: <Widget>[
        SettingsCard(
          children: <Widget>[
            for (int index = 0; index < items.length; index++)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.x5,
                  AppSpacing.x3,
                  AppSpacing.x2,
                  AppSpacing.x2,
                ),
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        if (items[index].icon != null) ...<Widget>[
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: palette.accent.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(
                                AppRadius.small,
                              ),
                            ),
                            child: Icon(
                              items[index].icon,
                              size: 19,
                              color: palette.accent,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.x4),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                items[index].title,
                                style: AppText.rowTitle,
                              ),
                              if (items[index].subtitle != null)
                                Text(
                                  hidden.contains(items[index].id)
                                      ? 'Hidden'
                                      : items[index].subtitle!,
                                  style: AppText.rowSubtitle,
                                ),
                            ],
                          ),
                        ),
                        Switch(
                          value: !hidden.contains(items[index].id),
                          onChanged: (_) => onToggle(items[index].id),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        TextButton.icon(
                          onPressed:
                              index == 0 ? null : () => onMove(index, -1),
                          icon:
                              const Icon(Icons.arrow_upward_rounded, size: 18),
                          label: const Text('Up'),
                        ),
                        TextButton.icon(
                          onPressed: index == items.length - 1
                              ? null
                              : () => onMove(index, 1),
                          icon: const Icon(
                            Icons.arrow_downward_rounded,
                            size: 18,
                          ),
                          label: const Text('Down'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (onReset != null)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('Reset to defaults'),
            ),
          ),
      ],
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.title,
    required this.children,
    this.actions,
    this.onReset,
    this.resetMessage,
  });

  final String title;
  final List<Widget> children;
  final List<Widget>? actions;

  /// Scoped Reset for this page. When null the page owns no persisted state.
  final VoidCallback? onReset;
  final String? resetMessage;

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      title: title,
      actions: actions,
      body: ListView(
        key: ValueKey<String>('settings-page-$title'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x2,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          ...children,
          if (onReset != null)
            SettingsResetButton(
              onReset: onReset!,
              message: resetMessage,
            ),
        ],
      ),
    );
  }
}

/// Confirms and performs a scoped reset, then reports the result.
class SettingsResetButton extends StatelessWidget {
  const SettingsResetButton({
    super.key,
    required this.onReset,
    this.message,
  });

  final VoidCallback onReset;
  final String? message;

  Future<void> _reset(BuildContext context) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Reset this section?',
      message: message ??
          'Only this section returns to its defaults. Other settings and '
              'your local data are unchanged.',
      confirmLabel: 'Reset',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    onReset();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(content: Text('Section reset to defaults')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        key: const ValueKey<String>('settings-reset'),
        onPressed: () => _reset(context),
        icon: const Icon(Icons.restart_alt_rounded),
        label: const Text('Reset this section'),
      ),
    );
  }
}

class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppShapes shapes = AppShapes.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.x4),
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(
          AppRadius.card * shapes.radiusScale,
        ),
        border: Border.all(color: palette.accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.info_outline_rounded, size: 20, color: palette.accent),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Text(
              message,
              style: AppText.caption.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
