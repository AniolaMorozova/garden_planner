/// налаштування застосунку, які зберігаються на пристрої (SharedPreferences)
class AppSettings {
  const AppSettings({
    this.notificationsEnabled = true,
    this.defaultReminderMinutes = 30,
    this.showCompletedTasks = true,
    this.lastEmail = '',
  });

  /// чи вмикати нагадування для нових робіт за замовчуванням (FR-12)
  final bool notificationsEnabled;

  /// за скільки хвилин нагадувати за замовчуванням
  final int defaultReminderMinutes;

  /// чи показувати виконані роботи на головному екрані
  final bool showCompletedTasks;

  /// остання пошта, з якою входили (підставляється на екрані входу)
  final String lastEmail;

  AppSettings copyWith({
    bool? notificationsEnabled,
    int? defaultReminderMinutes,
    bool? showCompletedTasks,
    String? lastEmail,
  }) =>
      AppSettings(
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
        defaultReminderMinutes:
            defaultReminderMinutes ?? this.defaultReminderMinutes,
        showCompletedTasks: showCompletedTasks ?? this.showCompletedTasks,
        lastEmail: lastEmail ?? this.lastEmail,
      );
}

/// варіанти «нагадати за …» у хвилинах
const List<int> reminderOptions = [10, 30, 60, 120, 1440];

/// підпис варіанта: «За 30 хв», «За 2 год», «За 1 день»
String reminderLabel(int minutes) => switch (minutes) {
      1440 => 'За 1 день',
      >= 60 => 'За ${minutes ~/ 60} год',
      _ => 'За $minutes хв',
    };
