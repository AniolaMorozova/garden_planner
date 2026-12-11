import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/reminder_service.dart';
import '../bloc/garden_bloc.dart';

/// стежить за роботами в GardenBloc і переплановує локальні нагадування
/// (FR-12): нова робота — нове нагадування, виконана чи видалена — скасоване
class ReminderSync extends StatelessWidget {
  const ReminderSync({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<GardenBloc, GardenState>(
      listenWhen: (previous, current) =>
          current.status == GardenStatus.ready &&
          (previous.status != GardenStatus.ready ||
              previous.tasks != current.tasks ||
              previous.plots != current.plots),
      listener: (context, state) => context
          .read<ReminderService>()
          .sync(state.tasks, state.plotName)
          .ignore(),
      child: child,
    );
  }
}
