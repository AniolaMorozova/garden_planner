import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/app_dependencies.dart';
import 'core/router/app_routes.dart';
import 'core/services/analytics_service.dart';
import 'core/services/crash_reporter.dart';
import 'core/services/image_picker_service.dart';
import 'core/services/reminder_service.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/garden_repository.dart';
import 'data/repositories/plants_repository.dart';
import 'data/repositories/plots_repository.dart';
import 'data/repositories/storage/storage_repository.dart';
import 'data/repositories/tasks_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/screens/auth_gate.dart';
import 'features/auth/screens/forgot_password_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/calendar/screens/task_form_screen.dart';
import 'features/garden/bloc/garden_bloc.dart';
import 'features/plants/screens/plant_form_screen.dart';
import 'features/plots/screens/plot_details_screen.dart';
import 'features/plots/screens/plot_form_screen.dart';
import 'features/profile/screens/change_password_screen.dart';
import 'features/profile/screens/edit_profile_screen.dart';
import 'features/profile/screens/profile_screen.dart';
import 'features/settings/cubit/settings_cubit.dart';
import 'features/settings/screens/settings_screen.dart';

/// кладе репозиторії та BLoC-и в дерево віджетів (Dependency Injection)
/// RepositoryProvider — доступ до репозиторіїв і сервісів,
/// BlocProvider — створює спільні BLoC-и, доступні на всіх екранах
class AppScope extends StatelessWidget {
  const AppScope({
    super.key,
    required this.authRepository,
    required this.gardenRepository,
    required this.settingsRepository,
    required this.analytics,
    required this.crashReporter,
    required this.child,
    this.storageRepository = const UnavailableStorageRepository(),
    this.imagePicker,
    this.reminderService = const DisabledReminderService(),
  });

  final AuthRepository authRepository;
  final GardenRepository gardenRepository;
  final SettingsRepository settingsRepository;
  final AnalyticsService analytics;
  final CrashReporter crashReporter;
  final Widget child;

  /// хмарне файлове сховище (Supabase Storage), у тестах — заглушка
  final StorageRepository storageRepository;
  final ImagePickerService? imagePicker;

  /// локальні нагадування про роботи (FR-12), у тестах — заглушка
  final ReminderService reminderService;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: authRepository),
        RepositoryProvider<GardenRepository>.value(value: gardenRepository),
        // репозиторії окремих колекцій для BLoC-ів створення/редагування
        RepositoryProvider<PlotsRepository>.value(value: gardenRepository),
        RepositoryProvider<PlantsRepository>.value(value: gardenRepository),
        RepositoryProvider<TasksRepository>.value(value: gardenRepository),
        RepositoryProvider<StorageRepository>.value(value: storageRepository),
        RepositoryProvider<ImagePickerService>(
          create: (_) => imagePicker ?? ImagePickerService(),
        ),
        RepositoryProvider<ReminderService>.value(value: reminderService),
        RepositoryProvider<SettingsRepository>.value(value: settingsRepository),
        RepositoryProvider<AnalyticsService>.value(value: analytics),
        RepositoryProvider<CrashReporter>.value(value: crashReporter),
      ],
      child: MultiBlocProvider(
        providers: [
          // BLoC отримує репозиторій через конструктор
          BlocProvider(create: (context) => AuthBloc(context.read<AuthRepository>())),
          BlocProvider(create: (context) => GardenBloc(context.read<GardenRepository>())),
          BlocProvider(create: (context) => SettingsCubit(context.read<SettingsRepository>())),
        ],
        child: child,
      ),
    );
  }
}

/// кореневий віджет застосунку gardenplan
class GardenPlanApp extends StatelessWidget {
  const GardenPlanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GardenPlan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.root,
      // firebase analytics відстежує переходи між іменованими маршрутами
      navigatorObservers: context.analytics.navigatorObservers,
      // таблиця маршрутів: назва екрана -> функція яка його створює
      routes: {
        AppRoutes.root: (_) => const AuthGate(),
        AppRoutes.register: (_) => const RegisterScreen(),
        AppRoutes.forgotPassword: (_) => const ForgotPasswordScreen(),
        AppRoutes.profile: (_) => const ProfileScreen(),
        AppRoutes.editProfile: (_) => const EditProfileScreen(),
        AppRoutes.changePassword: (_) => const ChangePasswordScreen(),
        AppRoutes.settings: (_) => const SettingsScreen(),
        AppRoutes.plotDetails: (_) => const PlotDetailsScreen(),
        AppRoutes.plotForm: (_) => const PlotFormScreen(),
        AppRoutes.plantForm: (_) => const PlantFormScreen(),
        AppRoutes.taskForm: (_) => const TaskFormScreen(),
      },
    );
  }
}
