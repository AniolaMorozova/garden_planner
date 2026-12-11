import 'package:flutter_test/flutter_test.dart';
import 'package:garden_planner/data/models/garden_task.dart';

/// повторювані роботи (FR-08) і найближче нагадування (FR-12)
void main() {
  GardenTask task(RepeatRule repeat) => GardenTask(
        id: 't1',
        title: 'Полив',
        type: TaskType.watering,
        plotId: 'p1',
        dateTime: DateTime(2026, 5, 4, 7, 30), // понеділок
        repeat: repeat,
        reminderMinutes: 30,
      );

  test('робота без повторення — лише в свій день', () {
    final t = task(RepeatRule.none);
    expect(t.isOn(DateTime(2026, 5, 4)), isTrue);
    expect(t.isOn(DateTime(2026, 5, 5)), isFalse);
  });

  test('щотижнева робота — кожен понеділок до кінця сезону', () {
    final t = task(RepeatRule.weekly);
    expect(t.isOn(DateTime(2026, 5, 11)), isTrue);
    expect(t.isOn(DateTime(2026, 5, 12)), isFalse);
    expect(t.isOn(DateTime(2026, 4, 27)), isFalse); // до початку
    expect(t.isOn(DateTime(2027, 1, 4)), isFalse); // наступний сезон
  });

  test('щомісячна і щоденна', () {
    expect(task(RepeatRule.monthly).isOn(DateTime(2026, 6, 4)), isTrue);
    expect(task(RepeatRule.monthly).isOn(DateTime(2026, 6, 5)), isFalse);
    expect(task(RepeatRule.daily).isOn(DateTime(2026, 8, 20)), isTrue);
  });

  test('найближче повторення після заданого моменту', () {
    final t = task(RepeatRule.weekly);
    expect(t.nextOccurrence(DateTime(2026, 5, 6)), DateTime(2026, 5, 11, 7, 30));
    expect(task(RepeatRule.none).nextOccurrence(DateTime(2026, 5, 6)), isNull);
  });
}
