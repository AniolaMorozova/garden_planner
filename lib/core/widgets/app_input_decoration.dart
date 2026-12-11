import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// спільний вигляд полів (як у AppTextField): підпис у рамці, біле тло
/// використовується у випадних списках і полях вибору дати/часу
InputDecoration appInputDecoration({
  required String label,
  String? hintText,
  Widget? suffixIcon,
  bool enabled = true,
}) {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    labelText: label,
    hintText: hintText,
    errorMaxLines: 2, // довгі помилки в полях на пів ширини
    floatingLabelBehavior: FloatingLabelBehavior.always,
    floatingLabelStyle: WidgetStateTextStyle.resolveWith(
      (states) => TextStyle(
        color: states.contains(WidgetState.error)
            ? AppColors.error
            : AppColors.labelGreen,
        fontWeight: FontWeight.w600,
      ),
    ),
    filled: true,
    fillColor: enabled ? Colors.white : AppColors.surfaceMuted,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    suffixIcon: suffixIcon,
    border: border(AppColors.fieldBorder),
    enabledBorder: border(AppColors.textSecondary.withValues(alpha: 0.5)),
    focusedBorder: border(AppColors.primary, 1.5),
    errorBorder: border(AppColors.error),
    focusedErrorBorder: border(AppColors.error, 1.5),
  );
}
