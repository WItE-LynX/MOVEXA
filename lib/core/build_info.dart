/// Static build identity shown on the About screen.
///
/// The stamp is baked into the APK. Update [stamp] immediately before the
/// release build so the About screen can prove which binary is installed.
class BuildInfo {
  const BuildInfo._();

  static const String phase = 'Phase 4.1';
  static const String version = '0.1.0 (1)';
  static const String stamp = '2026-11-29 13:24 | ef32c3e';
}
