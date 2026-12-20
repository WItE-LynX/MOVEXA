/// Static build identity shown on the About screen.
///
/// The stamp is baked into the APK. Update [stamp] immediately before the
/// release build so the About screen can prove which binary is installed.
class BuildInfo {
  const BuildInfo._();

  static const String phase = 'Public source';
  static const String version = '0.1.0 (5)';
  static const String stamp = '2026-12-20 | public-source';
}
