import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/uk_format.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/task_tile.dart';
import '../../../data/models/plot.dart';
import '../../garden/bloc/garden_bloc.dart';
import '../../garden/garden_actions.dart';
import '../../plants/widgets/plant_tile.dart';

/// перегляд ділянки (FR-06): CustomScrollView зі сліверами —
/// розгортуваний заголовок, інформація, список рослин і список робіт
/// в одному спільному скролі
class PlotDetailsScreen extends StatelessWidget {
  const PlotDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // id ділянки передали як аргумент маршруту
    final plotId = ModalRoute.of(context)!.settings.arguments as String;

    return BlocBuilder<GardenBloc, GardenState>(
      builder: (context, state) {
        final plot = state.plotById(plotId);
        // ділянку щойно видалили — показуємо заглушку
        if (plot == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: EmptyState(
                icon: Icons.grid_off_outlined,
                message: 'Ділянку видалено',
              ),
            ),
          );
        }
        final plants = state.plantsOf(plot.id);
        final tasks = state.tasksOfPlot(plot.id);

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              // заголовок, що згортається при прокручуванні
              SliverAppBar(
                pinned: true,
                expandedHeight: 160,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                actions: [
                  IconButton(
                    tooltip: 'Редагувати',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => Navigator.of(context)
                        .pushNamed(AppRoutes.plotForm, arguments: plot),
                  ),
                  IconButton(
                    tooltip: 'Видалити',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final deleted =
                          await GardenActions.deletePlot(context, plot);
                      if (deleted && context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(plot.name),
                  background: Container(
                    color: AppColors.primary,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: AppSpacing.large),
                    child: Icon(plot.type.icon,
                        size: 96, color: Colors.white.withValues(alpha: 0.25)),
                  ),
                ),
              ),
              // звичайний віджет усередині скролу — через SliverToBoxAdapter
              SliverToBoxAdapter(child: _PlotInfoCard(plot: plot)),
              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: 'Рослини (${plants.length})',
                  onAdd: () => Navigator.of(context)
                      .pushNamed(AppRoutes.plantForm, arguments: plot.id),
                ),
              ),
              if (plants.isEmpty)
                const SliverToBoxAdapter(
                  child: EmptyState(icon: Icons.eco_outlined, message: 'Рослин ще немає'),
                )
              else
                // список рослин, елементи будуються ліниво
                SliverList.builder(
                  itemCount: plants.length,
                  itemBuilder: (context, index) => PlantTile(
                    plant: plants[index],
                    onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.plantForm,
                        arguments: plants[index]),
                  ),
                ),
              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: 'Роботи (${tasks.length})',
                  onAdd: () => Navigator.of(context).pushNamed(
                      AppRoutes.taskForm,
                      arguments: plot.id),
                ),
              ),
              if (tasks.isEmpty)
                const SliverToBoxAdapter(
                  child: EmptyState(
                      icon: Icons.event_busy_outlined, message: 'Робіт ще немає'),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.medium, 0, AppSpacing.medium, AppSpacing.xl),
                  sliver: SliverList.separated(
                    itemCount: tasks.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.small),
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      return TaskTile(
                        task: task,
                        subtitle:
                            '${UkFormat.dayMonth(task.dateTime)}, ${task.timeLabel}',
                        onToggle: (isDone) => context
                            .read<GardenBloc>()
                            .add(TaskToggled(task.id, isDone)),
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRoutes.taskForm, arguments: task),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// картка з основною інформацією про ділянку
class _PlotInfoCard extends StatelessWidget {
  const _PlotInfoCard({required this.plot});

  final Plot plot;

  @override
  Widget build(BuildContext context) {
    Widget row(IconData icon, String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.textSecondary),
              const SizedBox(width: AppSpacing.small),
              Text('$label: ', style: const TextStyle(color: AppColors.textSecondary)),
              Expanded(
                child: Text(value,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        );

    return Container(
      margin: const EdgeInsets.all(AppSpacing.medium),
      padding: const EdgeInsets.all(AppSpacing.medium),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        children: [
          row(plot.type.icon, 'Тип', plot.type.label),
          row(Icons.straighten, 'Площа', plot.areaLabel),
          row(Icons.wb_sunny_outlined, 'Освітлення', plot.lighting.label),
          if (plot.notes.isNotEmpty)
            row(Icons.notes, 'Нотатки', plot.notes),
        ],
      ),
    );
  }
}

/// заголовок розділу з кнопкою «+»
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onAdd});

  final String title;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.medium, AppSpacing.small, AppSpacing.xs, AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: 'Додати',
            icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}
