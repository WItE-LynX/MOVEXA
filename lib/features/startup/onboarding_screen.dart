import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/artwork.dart';
import '../../core/ui/brand_mark.dart';
import '../profiles/profile_picker_screen.dart';

/// S02 - Onboarding, guest path only.
///
/// Google sign-in is a Phase 6 surface and never calls a network service here.
/// Finishing onboarding routes to the local profile gate.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  static const List<_Page> _pages = <_Page>[
    _Page(
      title: 'Every story, one place',
      body:
          'Anime, Movies & Series, Manga and Novels share one local library. '
          'Switch sections without losing your place.',
      artIndex: 0,
    ),
    _Page(
      title: 'Keep your place',
      body:
          'Progress, My List and History stay on this device. Incognito stops '
          'new history from being written.',
      artIndex: 2,
    ),
    _Page(
      title: 'Start as a guest',
      body:
          'Guests can browse, read and keep a local library. Sign-in, sync and '
          'tokens arrive in later phases; nothing is uploaded now.',
      artIndex: 5,
    ),
  ];

  bool get _last => _page == _pages.length - 1;

  void _finish() {
    AppSettingsScope.of(context).completeOnboarding();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const ProfilePickerScreen()),
      (Route<dynamic> route) => false,
    );
  }

  void _next() {
    if (_last) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: AppDurations.drawer,
      curve: AppCurves.drawer,
    );
  }

  void _google() {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Google sign-in is a later phase'),
          content: const Text(
            'MOVEXA v1 starts as a guest. Account sign-in, secure token '
            'storage and guest-data merge arrive with the account phase. No '
            'network request was made.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Continue as guest'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      key: const ValueKey<String>('onboarding-screen'),
      backgroundColor: palette.bg,
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: AppDurations.slow,
              child: Artwork(
                key: ValueKey<int>(_page),
                artIndex: _pages[_page].artIndex,
                seed: _pages[_page].title,
                dim: 0.45,
                glyphSize: 320,
                glyphOpacity: 0.06,
                glyphAlignment: Alignment.topRight,
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Colors.black.withValues(alpha: 0.24),
                    Colors.black.withValues(alpha: 0.72),
                    palette.bg,
                  ],
                  stops: const <double>[0, 0.55, 1],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 18, 0),
                  child: Row(
                    children: <Widget>[
                      const BrandMark(size: 22),
                      const SizedBox(width: 10),
                      Text(
                        'MOVEXA',
                        style: AppText.caption.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 3.4,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        key: const ValueKey<String>('onboarding-skip'),
                        onPressed: _finish,
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _pages.length,
                    onPageChanged: (int page) => setState(() => _page = page),
                    itemBuilder: (BuildContext context, int index) {
                      return _PageBody(page: _pages[index]);
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    for (int index = 0; index < _pages.length; index++)
                      AnimatedContainer(
                        duration: AppDurations.fast,
                        margin: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.x1,
                        ),
                        width: index == _page ? 22 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: index == _page
                              ? palette.accent
                              : palette.textTertiary,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x4),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageInset,
                  ),
                  child: Column(
                    children: <Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          key: const ValueKey<String>('onboarding-continue'),
                          onPressed: _next,
                          child: Text(_last ? 'Get started' : 'Continue'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const ValueKey<String>('onboarding-google'),
                          onPressed: _google,
                          icon: const Icon(Icons.account_circle_outlined),
                          label: const Text('Sign in with Google'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      Text(
                        'Guest data stays on this device. Guests can watch, '
                        'browse and download where rights allow, but do not '
                        'earn tokens.',
                        textAlign: TextAlign.center,
                        style: AppText.caption.copyWith(
                          color: palette.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.x4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Page {
  const _Page({
    required this.title,
    required this.body,
    required this.artIndex,
  });

  final String title;
  final String body;
  final int artIndex;
}

class _PageBody extends StatelessWidget {
  const _PageBody({required this.page});

  final _Page page;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageInset),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: palette.accent.withValues(alpha: 0.36),
              ),
            ),
            child: Icon(Icons.auto_awesome_rounded, color: palette.accent),
          ),
          const SizedBox(height: AppSpacing.x5),
          Text(page.title, style: AppText.largeTitle),
          const SizedBox(height: AppSpacing.x3),
          Text(
            page.body,
            style: AppText.bodyLarge.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
