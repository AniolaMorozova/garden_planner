import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// блок фото у формах ділянки й рослини, як на макеті лаби 2:
/// світло-зелений прямокутник з камерою і міткою «Фото»
/// (завантаження фото — у лабораторній №6)
class PhotoPlaceholder extends StatelessWidget {
  const PhotoPlaceholder({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(AppRadius.tile),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        onTap: onTap,
        child: SizedBox(
          height: 112,
          child: Stack(
            children: [
              const Center(
                child: Icon(Icons.photo_camera_outlined,
                    size: 48, color: AppColors.primaryDark),
              ),
              Positioned(
                right: AppSpacing.normal,
                bottom: AppSpacing.small,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Фото',
                      style: TextStyle(color: Colors.white, fontSize: 13)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
