import 'package:flutter/material.dart';

import '../../../data/models/plant.dart';

/// кольорова мітка статусу рослини: «Цвіте», «Плодоносить»
class PlantStatusBadge extends StatelessWidget {
  const PlantStatusBadge({super.key, required this.status});

  final PlantStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: status.color,
        ),
      ),
    );
  }
}
