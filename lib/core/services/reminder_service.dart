import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../data/models/garden_task.dart';

/// планування локальних нагадувань про роботи (FR-12)
/// сповіщення плануються на пристрої, тому працюють і без мережі
abstract interface class ReminderService {
  /// перепланувати нагадування за актуальним списком робіт
  Future<void> sync(List<GardenTask> tasks, String Function(String plotId) plotName);

  /// скасувати всі нагадування (вихід з облікового запису)
  Future<void> cancelAll();
}

/// заглушка для тестів і платформ без сповіщень
class DisabledReminderService implements ReminderService {
  const DisabledReminderService();

  @override
  Future<void> sync(List<GardenTask> tasks, String Function(String) plotName) async {}

  @override
  Future<void> cancelAll() async {}
}

/// реалізація через flutter_local_notifications
class LocalReminderService implements ReminderService {
  LocalReminderService._(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  /// Android обмежує кількість запланованих будильників, тож тримаємо
  /// лише найближчі нагадування; решта плануються при наступній синхронізації
  static const int _maxScheduled = 50;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'garden_reminders',
      'Нагадування про роботи',
      channelDescription: 'Нагадування про заплановані садові роботи',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  /// ініціалізація плагіна і запит дозволу на сповіщення (Android 13+)
  static Future<ReminderService> create() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const DisabledReminderService();
    }
    try {
      tz.initializeTimeZones();
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      await plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      return LocalReminderService._(plugin);
    } catch (e) {
      debugPrint('Reminders disabled: $e');
      return const DisabledReminderService();
    }
  }

  @override
  Future<void> sync(
    List<GardenTask> tasks,
    String Function(String plotId) plotName,
  ) async {
    final now = DateTime.now();
    // найближчий момент нагадування для кожної невиконаної роботи
    final upcoming = <(GardenTask, DateTime)>[];
    for (final task in tasks) {
      final minutes = task.reminderMinutes;
      if (task.isDone || minutes == null) continue;
      final before = Duration(minutes: minutes);
      final occurrence = task.nextOccurrence(now.add(before));
      if (occurrence == null) continue;
      upcoming.add((task, occurrence.subtract(before)));
    }
    upcoming.sort((a, b) => a.$2.compareTo(b.$2));

    // виконані й видалені роботи просто не потрапляють у новий список,
    // тому їхні нагадування скасовуються разом з усіма старими
    await _plugin.cancelAllPendingNotifications();
    for (final (task, at) in upcoming.take(_maxScheduled)) {
      await _plugin.zonedSchedule(
        id: task.id.hashCode & 0x7fffffff,
        title: task.title,
        body: '${plotName(task.plotId)} · о ${task.timeLabel}',
        // абсолютний момент часу: перетворюємо локальний час у UTC
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: _details,
        // неточний режим не потребує дозволу на точні будильники
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: task.id,
      );
    }
    debugPrint('Reminders scheduled: ${upcoming.length.clamp(0, _maxScheduled)}');
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAllPendingNotifications();
}
