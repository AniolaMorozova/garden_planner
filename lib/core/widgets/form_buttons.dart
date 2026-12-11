import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// дві кнопки внизу форм, як на макеті: «Скасувати» і «Зберегти»
class FormButtons extends StatelessWidget {
  const FormButtons({super.key, required this.onSave});

  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.pill),
    );
    const textStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
                side: const BorderSide(color: AppColors.primaryDark),
                shape: shape,
                textStyle: textStyle,
              ),
              child: const Text('Скасувати'),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.normal),
        Expanded(
          child: SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: onSave,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: shape,
                textStyle: textStyle,
              ),
              child: const Text('Зберегти'),
            ),
          ),
        ),
      ],
    );
  }
}
