/// Single source for copy that must not drift between screens.
class AppStrings {
  AppStrings._();

  /// CR-26 / D-TOK-46: the only tagline. It appears on Who's watching and
  /// nowhere else unless a later screen explicitly reuses this constant.
  static const String tagline = 'Your Gateway to Endless Fantasies.';
}
