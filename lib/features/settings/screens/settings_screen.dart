import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_dropdown_field.dart';
import '../../../core/widgets/feature_snackbar.dart';
import '../../../data/models/app_settings.dart';
import '../cubit/settings_cubit.dart';

/// налаштування застосунку (вимога 4): зберігаються на пристрої через
/// SharedPreferences і не зникають після перезапуску
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();

    return Scaffold(
      appBar: AppBar(title: const Text('Налаштування')),
      // BlocBuilder перемальовує екран після кожної зміни налаштувань
      body: BlocBuilder<SettingsCubit, AppSettings>(
        builder: (context, settings) => ListView(
          padding: const EdgeInsets.all(AppSpacing.large),
          children: [
            const _SectionTitle('Нагадування'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Нагадування для нових робіт'),
              subtitle: const Text('Вмикати нагадування за замовчуванням'),
              value: settings.notificationsEnabled,
              onChanged: cubit.setNotificationsEnabled,
            ),
            const SizedBox(height: AppSpacing.small),
            AppDropdownField<int>(
              label: 'Типовий час нагадування',
              value: settings.defaultReminderMinutes,
              items: reminderOptions,
              itemLabel: reminderLabel,
              enabled: settings.notificationsEnabled,
              onChanged: (value) {
                if (value != null) cubit.setDefaultReminderMinutes(value);
              },
            ),
            const SizedBox(height: AppSpacing.large),
            const _SectionTitle('Головний екран'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Показувати виконані роботи'),
              subtitle: const Text('Закреслені роботи у списку на сьогодні'),
              value: settings.showCompletedTasks,
              onChanged: cubit.setShowCompletedTasks,
            ),
            const SizedBox(height: AppSpacing.large),
            const _SectionTitle('Вхід'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.alternate_email),
              title: const Text('Запамʼятована пошта'),
              subtitle: Text(
                settings.lastEmail.isEmpty ? 'Немає' : settings.lastEmail,
              ),
              trailing: settings.lastEmail.isEmpty
                  ? null
                  : TextButton(
                      onPressed: () {
                        cubit.forgetEmail();
                        showAppSnackBar(context, 'Пошту забуто');
                      },
                      child: const Text('Забути'),
                    ),
            ),
            const SizedBox(height: AppSpacing.large),
            const Text(
              'Налаштування зберігаються на цьому пристрої '
              'і не зникають після перезапуску застосунку.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.labelGreen,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
