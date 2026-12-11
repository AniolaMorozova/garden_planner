import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/uk_format.dart';
import '../../../data/models/plant.dart';
import 'plant_status_badge.dart';

/// рядок рослини у списку (екран перегляду ділянки)
class PlantTile extends StatelessWidget {
  const PlantTile({super.key, required this.plant, required this.onTap});

  final Plant plant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final planted = plant.plantedAt;
    return ListTile(
      onTap: onTap,
      leading: const CircleAvatar(
        backgroundColor: AppColors.accentLight,
        child: Icon(Icons.eco, color: AppColors.primary),
      ),
      title: Text(plant.name),
      subtitle: Text(planted == null
          ? 'Дата посадки не вказана'
          : 'Посаджено ${UkFormat.dayMonthYear(planted)}'),
      trailing: PlantStatusBadge(status: plant.status),
    );
  }
}
