import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/uk_format.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/feature_snackbar.dart';
import '../../data/models/garden_task.dart';
import '../../data/models/plant.dart';
import '../../data/models/plot.dart';
import 'bloc/garden_bloc.dart';

/// спільні дії видалення з підтвердженням (списки, перегляд, форми)
/// повертають true, якщо користувач підтвердив видалення
abstract final class GardenActions {
  static Future<bool> deletePlot(BuildContext context, Plot plot) async {
    final bloc = context.read<GardenBloc>();
    final plants = bloc.state.plantsOf(plot.id).length;
    final tasks = bloc.state.tasksOfPlot(plot.id).length;
    // попереджаємо, що разом з ділянкою зникнуть її рослини й роботи (FR-06)
    final confirmed = await showConfirmDialog(
      context,
      title: 'Видалити ділянку?',
      message: '«${plot.name}» буде видалено разом з '
          '$plants ${UkFormat.plural(plants, 'рослиною', 'рослинами', 'рослинами')} '
          'і $tasks ${UkFormat.plural(tasks, 'роботою', 'роботами', 'роботами')}. '
          'Цю дію не можна скасувати.',
    );
    if (!confirmed || !context.mounted) return false;
    bloc.add(PlotDeleted(plot.id));
    showAppSnackBar(context, 'Ділянку «${plot.name}» видалено');
    return true;
  }

  static Future<bool> deletePlant(BuildContext context, Plant plant) async {
    final bloc = context.read<GardenBloc>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Видалити рослину?',
      message: '«${plant.name}» буде видалено. Роботи з цією рослиною '
          'залишаться в календарі.',
    );
    if (!confirmed || !context.mounted) return false;
    bloc.add(PlantDeleted(plant.id));
    showAppSnackBar(context, 'Рослину «${plant.name}» видалено');
    return true;
  }

  static Future<bool> deleteTask(BuildContext context, GardenTask task) async {
    final bloc = context.read<GardenBloc>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Видалити роботу?',
      message: '«${task.title}» буде видалено з календаря.',
    );
    if (!confirmed || !context.mounted) return false;
    bloc.add(TaskDeleted(task.id));
    showAppSnackBar(context, 'Роботу «${task.title}» видалено');
    return true;
  }

  /// новий унікальний id для створених записів
  static String newId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}';
}
