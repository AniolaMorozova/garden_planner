import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_input_decoration.dart';

/// поле лише для перегляду, яке при натисканні відкриває системний вибір
/// (дата посадки, дата й час роботи)
class AppPickerField extends StatelessWidget {
  const AppPickerField({
    super.key,
    required this.label,
    required this.valueText,
    required this.icon,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final String valueText; // «12 травня 2026» або «Не вказано»
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: InputDecorator(
        decoration: appInputDecoration(
          label: label,
          enabled: enabled,
          suffixIcon: Icon(icon, color: AppColors.textSecondary),
        ),
        child: Text(valueText, style: const TextStyle(fontSize: 16)),
      ),
    );
  }
}
