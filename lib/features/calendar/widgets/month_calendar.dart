import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/uk_format.dart';
import '../../../data/models/garden_task.dart';

/// місячний календар (FR-10), як на макеті: картка з вибором місяця і року,
/// сітка 7 стовпців (тиждень з неділі), дні з роботами позначені крапкою
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.selectedDay,
    required this.tasks,
    required this.onDaySelected,
    required this.onMonthChanged,
  });

  final DateTime month; // перший день потрібного місяця
  final DateTime selectedDay;
  final List<GardenTask> tasks; // усі роботи (для крапок)
  final ValueChanged<DateTime> onDaySelected;
  final ValueChanged<DateTime> onMonthChanged; // новий місяць

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // weekday: 1 — понеділок ... 7 — неділя; тиждень починаємо з неділі
    final leading = first.weekday % 7;
    final cells = ((leading + daysInMonth + 6) ~/ 7) * 7;
    final thisYear = DateTime.now().year;

    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.small, AppSpacing.xs, AppSpacing.small, AppSpacing.small),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: AppColors.fieldBorder),
      ),
      child: Column(
        children: [
          // стрілки і випадні списки місяця та року
          Row(
            children: [
              IconButton(
                tooltip: 'Попередній місяць',
                icon: const Icon(Icons.chevron_left),
                onPressed: () =>
                    onMonthChanged(DateTime(month.year, month.month - 1)),
              ),
              const Spacer(),
              _SmallDropdown<int>(
                value: month.month,
                items: [for (var m = 1; m <= 12; m++) m],
                label: (m) => UkFormat.months[m - 1],
                onChanged: (m) => onMonthChanged(DateTime(month.year, m)),
              ),
              const SizedBox(width: AppSpacing.small),
              _SmallDropdown<int>(
                value: month.year,
                items: [
                  for (var y = thisYear - 2; y <= thisYear + 3; y++) y,
                  if (month.year < thisYear - 2 || month.year > thisYear + 3)
                    month.year,
                ],
                label: (y) => '$y',
                onChanged: (y) => onMonthChanged(DateTime(y, month.month)),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Наступний місяць',
                icon: const Icon(Icons.chevron_right),
                onPressed: () =>
                    onMonthChanged(DateTime(month.year, month.month + 1)),
              ),
            ],
          ),
          // назви днів тижня
          Row(
            children: [
              for (final d in UkFormat.weekdaysShort)
                Expanded(
                  child: Center(
                    child: Text(d,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          // GridView.count: фіксовано 7 стовпців; shrinkWrap — сітка займає
          // лише потрібну висоту і прокручується разом з усією сторінкою
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1,
            children: [
              for (var i = 0; i < cells; i++)
                _buildCell(DateTime(month.year, month.month, i - leading + 1)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCell(DateTime date) {
    final inMonth = date.month == month.month;
    return _DayCell(
      date: date,
      inMonth: inMonth,
      isSelected: _sameDay(date, selectedDay),
      hasTasks: inMonth && tasks.any((t) => t.isOn(date)),
      onTap: onDaySelected,
    );
  }
}

/// компактний випадний список без рамки (місяць / рік)
class _SmallDropdown<T> extends StatelessWidget {
  const _SmallDropdown({
    required this.value,
    required this.items,
    required this.label,
    required this.onChanged,
  });

  final T value;
  final List<T> items;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.small),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.field),
        border: Border.all(color: AppColors.fieldBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
          items: [
            for (final item in items)
              DropdownMenuItem(value: item, child: Text(label(item))),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.inMonth,
    required this.isSelected,
    required this.hasTasks,
    required this.onTap,
  });

  final DateTime date;
  final bool inMonth; // дні сусідніх місяців — сірі
  final bool isSelected;
  final bool hasTasks;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final Color textColor = isSelected
        ? Colors.white
        : inMonth
            ? AppColors.textPrimary
            : AppColors.textSecondary.withValues(alpha: 0.5);
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: inMonth ? () => onTap(date) : null,
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected ? AppColors.primary : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${date.day}',
                style: TextStyle(fontSize: 15, color: textColor)),
            const SizedBox(height: 2),
            // крапка — у цей день є роботи
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasTasks
                    ? (isSelected ? Colors.white : AppColors.primary)
                    : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
