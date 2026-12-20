import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';

/// Quick-start guide opened from About.
class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  static const List<_GuideStep> _steps = <_GuideStep>[
    _GuideStep(
      icon: Icons.search_rounded,
      title: 'Find something',
      body: 'Scroll the rows on Home, or tap Search at the bottom.',
    ),
    _GuideStep(
      icon: Icons.play_circle_outline_rounded,
      title: 'Watch it',
      body: 'Open a title and tap Play. For a series, pick an episode first.',
    ),
    _GuideStep(
      icon: Icons.swap_horiz_rounded,
      title: "If it won't load",
      body: 'Tap the source name at the top and switch to another source.',
    ),
    _GuideStep(
      icon: Icons.download_outlined,
      title: 'Save for offline',
      body: 'On a title, tap Download — watch it later under Downloads.',
    ),
  ];

  static const List<_CommonQuestion> _questions = <_CommonQuestion>[
    _CommonQuestion(
      question: "A source isn't working?",
      answer: 'Sources come and go. Switch source from the top, or check '
          'Settings → Source health.',
    ),
    _CommonQuestion(
      question: 'Sub or Dub?',
      answer: 'Use the Sub / Dub toggle on an anime title.',
    ),
    _CommonQuestion(
      question: 'Where are my downloads?',
      answer: 'Settings → Downloads — watch them offline anytime.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return AppPageScaffold(
      title: 'How to use the app',
      body: ListView(
        key: const ValueKey<String>('how-it-works-scroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x2,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          Text(
            'A few taps to anything.',
            style: AppText.bodyLarge.copyWith(color: palette.textTertiary),
          ),
          const SizedBox(height: AppSpacing.x4),
          SettingsCard(
            children: <Widget>[
              for (final _GuideStep step in _steps)
                SettingsTile(
                  icon: step.icon,
                  title: step.title,
                  subtitle: step.body,
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.x1,
              AppSpacing.x2,
              AppSpacing.x1,
              AppSpacing.x2,
            ),
            child: Text(
              'Common questions',
              style: AppText.rowTitle.copyWith(
                color: palette.textTertiary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SettingsCard(
            children: <Widget>[
              for (final _CommonQuestion item in _questions)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x5,
                    vertical: AppSpacing.x3,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.question,
                        style: AppText.rowLabel.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.answer,
                        style: AppText.rowSubtitle.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GuideStep {
  const _GuideStep({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;
}

class _CommonQuestion {
  const _CommonQuestion({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;
}
