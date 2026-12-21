/// Static build identity shown on the About screen.
///
/// The stamp is baked into the APK. Update [stamp] immediately before the
/// release build so the About screen can prove which binary is installed.
class BuildInfo {
  const BuildInfo._();

  static const String phase = 'Public source';
  static const String version = '0.2.4 (4008)';
  static const String stamp = '2026-12-22 | v0.2.4 public-source';
}
