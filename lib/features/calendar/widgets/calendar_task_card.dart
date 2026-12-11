import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/uk_format.dart';
import '../../../data/models/garden_task.dart';

/// картка роботи під календарем, як на макеті: кольорова смужка типу
/// роботи, ліворуч час і ділянка, праворуч назва
class CalendarTaskCard extends StatelessWidget {
  const CalendarTaskCard({
    super.key,
    required this.task,
    required this.plotName,
    required this.onTap,
  });

  final GardenTask task;
  final String plotName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(AppRadius.card),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // смужка кольору типу роботи
              Container(width: 8, color: task.type.color),
              SizedBox(
                width: 96,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.normal, AppSpacing.small, AppSpacing.xs, AppSpacing.small),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(UkFormat.time(task.dateTime),
                          style: const TextStyle(fontSize: 15)),
                      Text(
                        plotName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.small, vertical: AppSpacing.normal),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      task.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: task.isDone
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        decoration:
                            task.isDone ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
