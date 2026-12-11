import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/feature_snackbar.dart';
import '../../../data/repositories/garden_repository.dart';
import '../../../core/services/reminder_service.dart';
import '../../garden/bloc/garden_bloc.dart';
import '../../garden/widgets/reminder_sync.dart';
import '../../main/main_shell.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../bloc/auth_bloc.dart';
import 'login_screen.dart';

/// кореневий екран: за станом AuthBloc показує вхід або головний екран
/// завдяки цьому сеанс відновлюється після перезапуску застосунку
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    // профіль змінився (нове імʼя чи фото) — оновлюємо документ users/{uid}
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          current.status == AuthStatus.authenticated &&
          previous.status == AuthStatus.authenticated &&
          (previous.user?.fullName != current.user?.fullName ||
              previous.user?.photoUrl != current.user?.photoUrl),
      listener: (context, state) => context
          .read<GardenRepository>()
          .syncUserProfile(state.user!)
          .ignore(),
      // BlocConsumer = BlocListener (одноразові дії) + BlocBuilder (перемальовка)
      child: BlocConsumer<AuthBloc, AuthState>(
        // реагуємо лише на зміну статусу (вхід/вихід), а не на зміну імені
        listenWhen: (previous, current) => previous.status != current.status,
        listener: (context, state) {
          // прибираємо екрани, відкриті поверх (реєстрація, профіль)
          Navigator.of(context).popUntil((route) => route.isFirst);
          final isSignedIn = state.status == AuthStatus.authenticated;
          context.analytics.logScreen(isSignedIn ? 'home' : 'login');
          if (isSignedIn) {
            // після входу завантажуємо дані саду
            context.read<GardenBloc>().add(GardenLoadRequested());
            final user = state.user!;
            // профіль користувача зберігаємо в документі users/{uid}
            context.read<GardenRepository>().syncUserProfile(user).ignore();
            if (state.isRestored) {
              showAppSnackBar(context, 'Сеанс відновлено. Ви увійшли як ${user.email}');
            } else {
              // свіжий вхід або реєстрація: вітаємо і запамʼятовуємо пошту
              context.read<SettingsCubit>().rememberEmail(user.email);
              showAppSnackBar(
                context,
                user.vocativeName.isEmpty
                    ? 'Ласкаво просимо до GardenPlan!'
                    : 'Вітаємо, ${user.vocativeName}!',
              );
            }
          } else {
            // після виходу нагадування попереднього користувача не потрібні
            context.read<ReminderService>().cancelAll().ignore();
          }
        },
        builder: (context, state) => switch (state.status) {
          AuthStatus.unknown => const _SplashScreen(),
          AuthStatus.unauthenticated => const LoginScreen(),
          // ReminderSync планує нагадування за роботами користувача (FR-12)
          AuthStatus.authenticated => const ReminderSync(child: MainShell()),
        },
      ),
    );
  }
}

/// заставка, поки firebase перевіряє збережений сеанс
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.eco, size: 64, color: AppColors.primary),
            SizedBox(height: AppSpacing.medium),
            Text(
              'GardenPlan',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: AppSpacing.large),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
