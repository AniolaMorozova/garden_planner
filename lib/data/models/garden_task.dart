import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// тип садової роботи (FR-08), колір — для міток у календарі
enum TaskType {
  planting('Посадка', Color(0xFF4E7A2C), Icons.spa_outlined),
  watering('Полив', Color(0xFF3D6FD6), Icons.water_drop_outlined),
  feeding('Підживлення', Color(0xFFE67E22), Icons.science_outlined),
  pruning('Обрізання', Color(0xFF8E44AD), Icons.content_cut),
  harvesting('Збір врожаю', Color(0xFFC0392B), Icons.shopping_basket_outlined),
  other('Інше', Color(0xFF6B6F63), Icons.more_horiz);

  const TaskType(this.label, this.color, this.icon);

  final String label;
  final Color color;
  final IconData icon;
}

/// правило повторення роботи
enum RepeatRule {
  none('Не повторювати'),
  daily('Щодня'),
  weekly('Щотижня'),
  monthly('Щомісяця');

  const RepeatRule(this.label);

  final String label;
}

/// запланована садова робота
class GardenTask {
  const GardenTask({
    required this.id,
    required this.title,
    required this.type,
    required this.plotId,
    required this.dateTime,
    this.plantId,
    this.repeat = RepeatRule.none,
    this.reminderMinutes, // null — нагадування вимкнене
    this.isDone = false, // значення за замовчуванням: ще не виконано
    this.notes = '',
    this.doneAt,
  });

  final String id;
  final String title; // «Полив томатів»
  final TaskType type;
  final String plotId; // ділянка
  final String? plantId; // рослина (необовʼязково)
  final DateTime dateTime; // дата й час
  final RepeatRule repeat;
  final int? reminderMinutes; // за скільки хвилин нагадати
  final bool isDone;
  final String notes;
  final DateTime? doneAt; // коли роботу відмічено виконаною (FR-09)

  /// «7:00», «14:30»
  String get timeLabel =>
      '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';

  /// чи припадає робота на цей день (FR-08)
  /// повторювана робота показується на кожну відповідну дату сезону:
  /// від дати першої роботи до кінця того самого року
  bool isOn(DateTime day) {
    // дати без часу в UTC, щоб перехід на літній час не зсував різницю днів
    final start = DateTime.utc(dateTime.year, dateTime.month, dateTime.day);
    final d = DateTime.utc(day.year, day.month, day.day);
    if (d == start) return true;
    if (repeat == RepeatRule.none || d.isBefore(start) || d.year != start.year) {
      return false;
    }
    return switch (repeat) {
      RepeatRule.daily => true,
      RepeatRule.weekly => d.difference(start).inDays % 7 == 0,
      RepeatRule.monthly => d.day == start.day,
      RepeatRule.none => false,
    };
  }

  /// найближчий час виконання роботи, не раніше [from] (з урахуванням
  /// повторення); null — якщо більше повторень у цьому сезоні немає
  DateTime? nextOccurrence(DateTime from) {
    if (!dateTime.isBefore(from)) return dateTime;
    if (repeat == RepeatRule.none) return null;
    var day = DateTime(from.year, from.month, from.day);
    for (var i = 0; i < 370 && day.year <= dateTime.year; i++) {
      if (isOn(day)) {
        final at = DateTime(day.year, day.month, day.day,
            dateTime.hour, dateTime.minute);
        if (!at.isBefore(from)) return at;
      }
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return null;
  }

  /// обʼєкт незмінний (усі поля final), тому для зміни створюємо копію.
  /// clearPlant / clearReminder — щоб можна було «стерти» необовʼязкове поле
  GardenTask copyWith({
    String? title,
    TaskType? type,
    String? plotId,
    String? plantId,
    bool clearPlant = false,
    DateTime? dateTime,
    RepeatRule? repeat,
    int? reminderMinutes,
    bool clearReminder = false,
    bool? isDone,
    String? notes,
  }) =>
      GardenTask(
        id: id,
        title: title ?? this.title,
        type: type ?? this.type,
        plotId: plotId ?? this.plotId,
        plantId: clearPlant ? null : (plantId ?? this.plantId),
        dateTime: dateTime ?? this.dateTime,
        repeat: repeat ?? this.repeat,
        reminderMinutes:
            clearReminder ? null : (reminderMinutes ?? this.reminderMinutes),
        isDone: isDone ?? this.isDone, // ?? — якщо null, лишаємо старе
        notes: notes ?? this.notes,
        // дата виконання ставиться при відмітці й стирається при знятті
        doneAt: isDone == null
            ? doneAt
            : (isDone ? (doneAt ?? DateTime.now()) : null),
      );

  /// перетворення в документ Firestore
  Map<String, dynamic> toFirestore() => {
        'title': title,
        'type': type.name,
        'plotId': plotId,
        'plantId': plantId,
        'dateTime': Timestamp.fromDate(dateTime),
        'repeat': repeat.name,
        'reminderMinutes': reminderMinutes,
        'isDone': isDone,
        'doneAt': doneAt == null ? null : Timestamp.fromDate(doneAt!),
        'notes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  /// створення моделі з документа Firestore
  factory GardenTask.fromFirestore(String id, Map<String, dynamic> data) =>
      GardenTask(
        id: id,
        title: data['title'] as String? ?? '',
        type: TaskType.values.asNameMap()[data['type']] ?? TaskType.other,
        plotId: data['plotId'] as String? ?? '',
        plantId: data['plantId'] as String?,
        dateTime:
            (data['dateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
        repeat:
            RepeatRule.values.asNameMap()[data['repeat']] ?? RepeatRule.none,
        reminderMinutes: (data['reminderMinutes'] as num?)?.toInt(),
        isDone: data['isDone'] as bool? ?? false,
        doneAt: (data['doneAt'] as Timestamp?)?.toDate(),
        notes: data['notes'] as String? ?? '',
      );
}
