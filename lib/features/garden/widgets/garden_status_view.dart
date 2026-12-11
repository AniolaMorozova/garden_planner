import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../bloc/garden_bloc.dart';

/// показує стан завантаження даних саду (вимога 3.3):
/// індикатор, помилку з кнопкою «Повторити» або сам вміст
class GardenStatusView extends StatelessWidget {
  const GardenStatusView({
    super.key,
    required this.state,
    required this.childBuilder,
  });

  final GardenState state;
  final Widget Function() childBuilder;

  @override
  Widget build(BuildContext context) {
    switch (state.status) {
      case GardenStatus.initial:
      case GardenStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case GardenStatus.failure:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48, color: AppColors.error),
              const SizedBox(height: AppSpacing.normal),
              const Text('Не вдалося завантажити дані'),
              TextButton(
                onPressed: () =>
                    context.read<GardenBloc>().add(GardenLoadRequested()),
                child: const Text('Повторити'),
              ),
            ],
          ),
        );
      case GardenStatus.ready:
        return childBuilder();
    }
  }
}
