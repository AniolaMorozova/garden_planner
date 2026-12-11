import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/uk_format.dart';
import '../../../core/widgets/network_photo.dart';
import '../../../data/models/plant.dart';

/// картка рослини у списку (як на макеті): місце для фото, назва,
/// «Теплиця • посаджено 01.05», статус з кольоровою крапкою і меню «⋮»
class PlantCard extends StatelessWidget {
  const PlantCard({
    super.key,
    required this.plant,
    required this.plotName,
    required this.onTap,
    required this.onDelete,
  });

  final Plant plant;
  final String plotName;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  String get _details {
    final date = plant.plantedAt;
    if (date == null) return plotName;
    final verb = plant.status == PlantStatus.planned ? 'планується' : 'посаджено';
    return '$plotName • $verb ${UkFormat.shortDate(date)}';
  }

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
              AppSpacing.medium, AppSpacing.normal, AppSpacing.xs, AppSpacing.normal),
          child: Row(
            children: [
              // фото рослини з хмарного сховища (або заглушка)
              NetworkPhoto(
                url: plant.photoUrl,
                width: 52,
                height: 52,
                borderRadius: AppRadius.field,
                placeholderIcon: Icons.eco_outlined,
              ),
              const SizedBox(width: AppSpacing.normal),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plant.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    // статус: кольорова крапка + назва
                    Text(
                      '● ${plant.status.label}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: plant.status.color,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Дії',
                onSelected: (value) => value == 'edit' ? onTap() : onDelete(),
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
