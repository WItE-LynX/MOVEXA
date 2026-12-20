import '../../../core/settings/app_settings.dart';

/// CR-50: what the title hero should do with an official trailer.
///
/// `none` means there is no usable trailer id, so the hero is a polished
/// poster. `posterWithPlay` keeps the poster and adds a glass play button for
/// a deliberate tap. `autoplay` starts the muted embed after three seconds.
enum HeroTrailerMode { none, posterWithPlay, autoplay }

/// YouTube ids are 11 characters of `A-Z a-z 0-9 _ -`. Anything else is
/// rejected before it can reach the embed URL or wrapper HTML.
bool isValidTrailerId(String? id) {
  if (id == null) return false;
  return RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id.trim());
}

/// Pure eligibility rule so the hero widget, tests and device checklist share
/// one answer. Autoplay is allowed only when every gate is open; the manual
/// play button remains available for reduce motion, Kids Mode and Off.
HeroTrailerMode resolveHeroTrailerMode({
  required String? trailerId,
  required bool configured,
  required bool reduceMotion,
  required bool kidsBlocked,
  required TrailerAutoplayPolicy policy,
  required bool online,
  required bool onWifi,
}) {
  if (!isValidTrailerId(trailerId)) return HeroTrailerMode.none;
  if (reduceMotion || kidsBlocked) return HeroTrailerMode.posterWithPlay;
  if (policy == TrailerAutoplayPolicy.off) {
    return HeroTrailerMode.posterWithPlay;
  }
  if (!configured || !online) return HeroTrailerMode.posterWithPlay;
  if (policy == TrailerAutoplayPolicy.wifiOnly && !onWifi) {
    return HeroTrailerMode.posterWithPlay;
  }
  return HeroTrailerMode.autoplay;
}

/// CR-50: the audio preference is remembered for the session (not persisted).
class HeroTrailerSession {
  HeroTrailerSession._();

  static bool audioEnabled = false;

  static void reset() => audioEnabled = false;
}
