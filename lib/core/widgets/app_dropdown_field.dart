import 'package:flutter/material.dart';

import 'app_input_decoration.dart';

/// випадний список у стилі застосунку (тип ділянки, статус рослини тощо)
/// працює всередині Form: має validator
class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.validator,
    this.enabled = true,
    this.hintText,
  });

  final String label;
  final T? value; // вибране значення
  final List<T> items; // усі варіанти
  final String Function(T item) itemLabel; // як показати варіант текстом
  final ValueChanged<T?> onChanged;
  final FormFieldValidator<T>? validator;
  final bool enabled;
  final String? hintText;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      // key змушує поле оновитись, якщо значення змінили ззовні
      key: ValueKey(value),
      initialValue: value,
      isExpanded: true, // довгі назви обрізаються, а не вилазять
      decoration: appInputDecoration(
        label: label,
        hintText: hintText,
        enabled: enabled,
      ),
      items: [
        for (final item in items)
          DropdownMenuItem<T>(
            value: item,
            child: Text(itemLabel(item), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: enabled ? onChanged : null,
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
    );
  }
}
