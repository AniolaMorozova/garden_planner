import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/uk_format.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_app_bar.dart';
import '../../garden/bloc/garden_bloc.dart';
import '../../garden/widgets/garden_status_view.dart';
import '../widgets/calendar_task_card.dart';
import '../widgets/month_calendar.dart';

/// розділ «Календар» (FR-10): місяць з позначеними днями і список
/// робіт на вибраний день
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  // ефемерний стан: який місяць показано і який день вибрано
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = DateTime.now();

  /// новий місяць: вибраним стає його перший день (або сьогодні)
  void _changeMonth(DateTime month) => setState(() {
        _month = month;
        final now = DateTime.now();
        _selectedDay = month.year == now.year && month.month == now.month
            ? now
            : month;
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SectionAppBar(title: 'Календар робіт'),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add_task_calendar',
        tooltip: 'Нова робота',
        // нова робота на вибраний день
        onPressed: () => Navigator.of(context)
            .pushNamed(AppRoutes.taskForm, arguments: _selectedDay),
        child: const Icon(Icons.add),
      ),
      body: BlocBuilder<GardenBloc, GardenState>(
        builder: (context, state) => GardenStatusView(
          state: state,
          childBuilder: () {
            final dayTasks = state.tasksOn(_selectedDay);
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.medium, AppSpacing.xs, AppSpacing.medium, 96),
              children: [
                MonthCalendar(
                  month: _month,
                  selectedDay: _selectedDay,
                  tasks: state.tasks,
                  onDaySelected: (day) => setState(() => _selectedDay = day),
                  onMonthChanged: _changeMonth,
                ),
                const SizedBox(height: AppSpacing.medium),
                // дата і кількість робіт, як на макеті
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs, vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      Text(
                        UkFormat.dayMonth(_selectedDay),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Text(
                        '${dayTasks.length} ${UkFormat.plural(dayTasks.length, 'робота', 'роботи', 'робіт')}',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
                if (dayTasks.isEmpty)
                  const EmptyState(
                    icon: Icons.event_available_outlined,
                    message: 'На цей день робіт немає',
                  ),
                for (final task in dayTasks)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: CalendarTaskCard(
                      task: task,
                      plotName: state.plotName(task.plotId),
                      onTap: () => Navigator.of(context)
                          .pushNamed(AppRoutes.taskForm, arguments: task),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
