import 'package:material_ui/material_ui.dart';

import '../local/app_database.dart';

/// Kullanıcı tercihleri (SQLite `settings` tablosunda saklanır).
class SettingsController extends ChangeNotifier {
  SettingsController(this._db);

  final AppDatabase _db;

  static const _kTheme = 'app.theme_mode';
  static const _kNotifyMatches = 'app.notify_matches';
  static const _kNotifyMessages = 'app.notify_messages';
  static const _kOnboarded = 'app.onboarded';

  // Varsayılan açık görünüm: uygulama çoğunlukla gündüz, dışarıda kullanılıyor.
  ThemeMode _themeMode = ThemeMode.light;
  bool _notifyMatches = true;
  bool _notifyMessages = true;
  bool _onboarded = false;

  ThemeMode get themeMode => _themeMode;
  bool get notifyMatches => _notifyMatches;
  bool get notifyMessages => _notifyMessages;
  bool get onboarded => _onboarded;

  Future<void> load() async {
    _themeMode = switch (await _db.getSetting(_kTheme)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
    _notifyMatches = (await _db.getSetting(_kNotifyMatches)) != 'false';
    _notifyMessages = (await _db.getSetting(_kNotifyMessages)) != 'false';
    _onboarded = (await _db.getSetting(_kOnboarded)) == 'true';
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _db.setSetting(_kTheme, switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
  }

  Future<void> setNotifyMatches(bool value) async {
    _notifyMatches = value;
    notifyListeners();
    await _db.setSetting(_kNotifyMatches, '$value');
  }

  Future<void> setNotifyMessages(bool value) async {
    _notifyMessages = value;
    notifyListeners();
    await _db.setSetting(_kNotifyMessages, '$value');
  }

  Future<void> setOnboarded() async {
    _onboarded = true;
    notifyListeners();
    await _db.setSetting(_kOnboarded, 'true');
  }
}
