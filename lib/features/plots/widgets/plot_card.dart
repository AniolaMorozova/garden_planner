import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/uk_format.dart';
import '../../../core/widgets/network_photo.dart';
import '../../../data/models/plot.dart';

/// картка ділянки у списку (як на макеті): місце для фото, назва, площа, освітлення,
/// кількість рослин і меню «⋮» (редагувати / видалити)
class PlotCard extends StatelessWidget {
  const PlotCard({
    super.key,
    required this.plot,
    required this.plantsCount,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Plot plot;
  final int plantsCount;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.normal,
            AppSpacing.xs,
            AppSpacing.normal,
          ),
          child: Row(
            children: [
              // фото ділянки з хмарного сховища (або заглушка)
              NetworkPhoto(
                url: plot.photoUrl,
                width: 52,
                height: 52,
                borderRadius: AppRadius.field,
              ),
              const SizedBox(width: AppSpacing.normal),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plot.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${plot.areaLabel} • ${plot.lighting.label}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$plantsCount ${UkFormat.plural(plantsCount, 'рослина', 'рослини', 'рослин')}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.labelGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              // меню «⋮» з діями над ділянкою
              PopupMenuButton<String>(
                tooltip: 'Дії',
                onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Редагувати')),
                  PopupMenuItem(value: 'delete', child: Text('Видалити')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
