import 'package:shared_preferences/shared_preferences.dart';

/// Per-title airing alerts opted in from Detail or Schedule.
///
/// Stored locally as a string list so both surfaces agree on the state without
/// a network account. Tests run without the preferences plugin: the in-memory
/// set still works and persistence simply fails silently.
class TitleAlertStore {
  TitleAlertStore._();

  static final TitleAlertStore instance = TitleAlertStore._();
  static const String _prefsKey = 'notify.title_alerts.v1';

  final Set<String> _ids = <String>{};
  bool _loaded = false;

  bool get loaded => _loaded;
  Set<String> get ids => Set<String>.unmodifiable(_ids);

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      _ids.addAll(prefs.getStringList(_prefsKey) ?? const <String>[]);
    } catch (_) {
      // No plugin in widget tests.
    }
  }

  bool isOn(String titleId) => _ids.contains(titleId);

  Future<bool> toggle(String titleId) async {
    await load();
    final bool next = !_ids.remove(titleId);
    if (next) _ids.add(titleId);
    await _persist();
    return next;
  }

  Future<void> setOn(String titleId, bool value) async {
    await load();
    if (value) {
      _ids.add(titleId);
    } else {
      _ids.remove(titleId);
    }
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, _ids.toList(growable: false));
    } catch (_) {
      // In-memory fallback.
    }
  }
}
