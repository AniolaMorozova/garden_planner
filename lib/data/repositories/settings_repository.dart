import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// зберігає налаштування застосунку на пристрої через SharedPreferences
/// (пари «ключ — значення», переживають перезапуск застосунку)
class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  // ключі, під якими лежать значення
  static const _kNotifications = 'settings.notifications_enabled';
  static const _kReminder = 'settings.default_reminder_minutes';
  static const _kShowCompleted = 'settings.show_completed_tasks';
  static const _kLastEmail = 'auth.last_email';

  /// створює репозиторій (getInstance — асинхронний, тому static async)
  static Future<SettingsRepository> create() async =>
      SettingsRepository(await SharedPreferences.getInstance());

  /// читаємо всі налаштування; якщо значення ще немає — ?? дає типове
  AppSettings load() => AppSettings(
        notificationsEnabled: _prefs.getBool(_kNotifications) ?? true,
        defaultReminderMinutes: _prefs.getInt(_kReminder) ?? 30,
        showCompletedTasks: _prefs.getBool(_kShowCompleted) ?? true,
        lastEmail: _prefs.getString(_kLastEmail) ?? '',
      );

  Future<void> setNotificationsEnabled(bool value) =>
      _prefs.setBool(_kNotifications, value);

  Future<void> setDefaultReminderMinutes(int minutes) =>
      _prefs.setInt(_kReminder, minutes);

  Future<void> setShowCompletedTasks(bool value) =>
      _prefs.setBool(_kShowCompleted, value);

  Future<void> setLastEmail(String email) =>
      _prefs.setString(_kLastEmail, email);

  /// видалення пари «ключ — значення»
  Future<void> clearLastEmail() => _prefs.remove(_kLastEmail);
}
