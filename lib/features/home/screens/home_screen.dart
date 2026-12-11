import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/uk_format.dart';
import '../../../core/widgets/current_user_builder.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/task_tile.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../data/models/garden_task.dart';
import '../../garden/bloc/garden_bloc.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../widgets/day_summary_card.dart';
import '../widgets/quick_action_button.dart';

/// головний екран (FR-05, FR-09)
/// імʼя та фото — зі стану AuthBloc, роботи на сьогодні — з GardenBloc
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenCalendar});

  /// перемкнутися на вкладку «Календар» (кнопка «Усі»)
  final VoidCallback onOpenCalendar;

  /// галочка на картці: подія для BLoC + власна подія аналітики
  void _toggleTask(BuildContext context, GardenTask task, bool isDone) {
    context.read<GardenBloc>().add(TaskToggled(task.id, isDone));
    context.analytics.logTaskToggled(taskType: task.type.name, isDone: isDone);
  }

  /// швидка дія: логуємо подію і відкриваємо відповідну форму
  void _onQuickAction(BuildContext context, String action, String route) {
    context.analytics.logQuickAction(action);
    Navigator.of(context).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final sectionTitle = textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );

    return Scaffold(
      // FAB — кругла кнопка «+» у правому нижньому куті
      floatingActionButton: FloatingActionButton(
        tooltip: 'Нова робота',
        heroTag: 'add_task_home',
        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.taskForm),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        // ListView — прокручуваний список: якщо робіт багато, екран гортається
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.normal,
            AppSpacing.medium,
            96, // знизу місце, щоб FAB не закривав останню картку
          ),
          children: [
            // привітання, дата й аватар (оновлюються після зміни профілю)
            CurrentUserBuilder(
              builder: (context, user) => Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.vocativeName.isEmpty
                              ? 'Привіт!'
                              : 'Привіт, ${user.vocativeName}!',
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          // сьогоднішня дата
                          UkFormat.weekdayDayMonth(DateTime.now()),
                          style:
                              const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  UserAvatar(
                    initials: user.initials,
                    photoUrl: user.photoUrl,
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.profile),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            // підсумок дня рахується з усіх робіт на сьогодні
            BlocBuilder<GardenBloc, GardenState>(
              builder: (context, state) {
                final today = state.tasksOn(DateTime.now());
                return DaySummaryCard(
                  total: today.length,
                  done: today.where((t) => t.isDone).length,
                );
              },
            ),
            const SizedBox(height: AppSpacing.large),
            Text('Швидкі дії', style: sectionTitle),
            const SizedBox(height: AppSpacing.normal),
            Row(
              children: [
                // Expanded — три кнопки ділять ширину порівну.
                Expanded(
                  child: QuickActionButton(
                    icon: Icons.calendar_today_outlined,
                    label: 'Робота',
                    onTap: () =>
                        _onQuickAction(context, 'new_task', AppRoutes.taskForm),
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: QuickActionButton(
                    icon: Icons.eco_outlined,
                    label: 'Рослина',
                    onTap: () =>
                        _onQuickAction(context, 'new_plant', AppRoutes.plantForm),
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: QuickActionButton(
                    icon: Icons.grid_on_outlined,
                    label: 'Ділянка',
                    onTap: () =>
                        _onQuickAction(context, 'new_plot', AppRoutes.plotForm),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.large),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Роботи на сьогодні', style: sectionTitle),
                TextButton(
                  onPressed: onOpenCalendar,
                  child: const Text('Усі'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            // список робіт на сьогодні зі стану GardenBloc;
            // налаштування «показувати виконані» — з SettingsCubit
            BlocBuilder<GardenBloc, GardenState>(
              builder: (context, state) {
                if (state.status != GardenStatus.ready) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSpacing.large),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final showDone = context.select(
                    (SettingsCubit c) => c.state.showCompletedTasks);
                final tasks = state
                    .tasksOn(DateTime.now())
                    .where((t) => showDone || !t.isDone)
                    .toList();
                if (tasks.isEmpty) {
                  return const EmptyState(
                    icon: Icons.event_available_outlined,
                    message: 'На сьогодні робіт немає',
                  );
                }
                return Column(
                  children: [
                    // collection-for: картка TaskTile для кожної роботи
                    for (final task in tasks)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.normal),
                        child: TaskTile(
                          task: task,
                          subtitle:
                              '${state.plotName(task.plotId)} (${task.timeLabel})',
                          onToggle: (isDone) => _toggleTask(context, task, isDone),
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRoutes.taskForm, arguments: task),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}