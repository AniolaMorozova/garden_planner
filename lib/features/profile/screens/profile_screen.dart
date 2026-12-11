import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/uk_format.dart';
import '../../../core/widgets/current_user_builder.dart';
import '../../../core/widgets/feature_snackbar.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../garden/bloc/garden_bloc.dart';
import '../widgets/profile_menu_tile.dart';
import '../widgets/profile_stats_card.dart';

/// профіль користувача (FR-02, FR-04)
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isSigningOut = false;

  void _logout() {
    setState(() => _isSigningOut = true);
    // подія для AuthBloc; AuthGate закриє профіль і покаже екран входу
    context.read<AuthBloc>().add(AuthLogoutRequested());
    showAppSnackBar(context, 'Ви вийшли з облікового запису');
  }

  /// діалог для перевірки firebase crashlytics (завдання 2)
  Future<void> _showCrashlyticsTest() async {
    final crash = context.crash;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Тест Crashlytics'),
        content: const Text(
          'Нефатальна помилка реєструється одразу, застосунок працює далі.\n\n'
          'Фатальний збій аварійно закриє застосунок, звіт надійде після '
          'наступного запуску.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('crash'),
            child: const Text('Фатальний збій'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('non-fatal'),
            child: const Text('Нефатальна помилка'),
          ),
        ],
      ),
    );
    if (choice == 'non-fatal') {
      await crash.sendTestNonFatal();
      if (!mounted) return;
      showAppSnackBar(context, 'Тестову помилку надіслано в Crashlytics');
    } else if (choice == 'crash') {
      crash.testCrash();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Профіль'),
        actions: [
          // меню з трьома крапками
          PopupMenuButton<String>(
            tooltip: 'Більше',
            onSelected: (value) {
              switch (value) {
                case 'edit':
                  Navigator.of(context).pushNamed(AppRoutes.editProfile);
                case 'crashlytics':
                  _showCrashlyticsTest();
                case 'logout':
                  _logout();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit', child: Text('Редагувати профіль')),
              PopupMenuItem(
                value: 'crashlytics',
                child: Text('Тест Crashlytics'),
              ),
              PopupMenuItem(value: 'logout', child: Text('Вийти')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        // дані користувача з firebase auth, оновлюються після редагування
        child: CurrentUserBuilder(
          builder: (context, user) => ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.large,
              AppSpacing.medium,
              AppSpacing.large,
              AppSpacing.large,
            ),
            children: [
              // великий аватар з кнопкою камери
              Center(
                child: UserAvatar(
                  initials: user.initials,
                  photoUrl: user.photoUrl,
                  radius: 60,
                  onCameraTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.editProfile),
                ),
              ),
              const SizedBox(height: AppSpacing.normal),
              Text(
                user.fullName.isEmpty ? 'Без імені' : user.fullName,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                user.email,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              if (user.createdAt != null) ...[
                const SizedBox(height: 2),
                Text(
                  'З нами з ${UkFormat.dayMonthYear(user.createdAt!.toLocal())}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.large),
              // статистика рахується з даних GardenBloc
              // BlocBuilder перемальовує картку, коли змінюються дані саду
              BlocBuilder<GardenBloc, GardenState>(
                builder: (context, garden) => ProfileStatsCard(
                  stats: [
                    ProfileStat(
                      value: garden.plots.length,
                      label: UkFormat.plural(garden.plots.length, 'ділянка',
                          'ділянки', 'ділянок'),
                    ),
                    ProfileStat(
                      value: garden.plants.length,
                      label: UkFormat.plural(garden.plants.length, 'рослина',
                          'рослини', 'рослин'),
                    ),
                    ProfileStat(
                      value: garden.tasks.length,
                      label: UkFormat.plural(garden.tasks.length, 'робота',
                          'роботи', 'робіт'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              ProfileMenuTile(
                icon: Icons.edit_outlined,
                title: 'Редагувати профіль',
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.editProfile),
              ),
              const Divider(height: 1),
              ProfileMenuTile(
                icon: Icons.lock_outline,
                title: 'Змінити пароль',
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.changePassword),
              ),
              const Divider(height: 1),
              // налаштування сповіщень зберігаються на пристрої
              ProfileMenuTile(
                icon: Icons.notifications_none,
                title: 'Сповіщення та налаштування',
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.settings),
              ),
              const SizedBox(height: AppSpacing.xl + AppSpacing.small),
              // червоний текст, сіра рамка, як на макеті
              SecondaryButton(
                label: _isSigningOut
                    ? 'Виходимо...'
                    : 'Вийти з облікового запису',
                foregroundColor: AppColors.error,
                borderColor: AppColors.textSecondary,
                onPressed: _isSigningOut ? null : _logout,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
