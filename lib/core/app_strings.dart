/// Single source for copy that must not drift between screens.
class AppStrings {
  AppStrings._();

  /// CR-26 / D-TOK-46: the only tagline. It appears on Who's watching and
  /// nowhere else unless a later screen explicitly reuses this constant.
  static const String tagline = 'Your Gateway to Endless Fantasies.';

  /// CR-53: profile caption. Alternatives are logged in A3-D16.
  static const String shareLine = 'Loving MOVEXA? Share it with your friends!';

  /// CR-53: exact system-share payload; there is no store link yet.
  static const String sharePayload =
      'MOVEXA: Your Gateway to Endless Fantasies.';
}
