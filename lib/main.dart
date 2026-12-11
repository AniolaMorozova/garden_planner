import 'dart:ui';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/services/analytics_service.dart';
import 'core/services/crash_reporter.dart';
import 'core/services/reminder_service.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'core/config/supabase_config.dart';
import 'data/repositories/firestore/firestore_garden_repository.dart';
import 'data/repositories/storage/storage_repository.dart';
import 'data/repositories/storage/supabase_storage_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'firebase_options.dart';

/// точка входу: ініціалізує firebase і локальне сховище,
/// налаштовує crashlytics і запускає застосунок
Future<void> main() async {
  // потрібно перед будь-якими викликами платформного коду до runApp
  WidgetsFlutterBinding.ensureInitialized();

  // підключення до проєкту firebase (налаштування з flutterfire configure)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final crashlytics = FirebaseCrashlytics.instance;

  // помилки, перехоплені фреймворком flutter (наприклад, під час build)
  FlutterError.onError = crashlytics.recordFlutterFatalError;

  // необроблені асинхронні помилки кореневого ізоляту поза flutter
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    crashlytics.recordError(error, stackTrace, fatal: true);
    return true; // помилку оброблено
  };

  // сервіси та репозиторії створюються один раз на весь застосунок
  final analytics = AnalyticsService(FirebaseAnalytics.instance);
  final crashReporter = CrashReporter(crashlytics);
  final authRepository = FirebaseAuthRepository(
    analytics: analytics,
    crashReporter: crashReporter,
  );
  // локальне сховище налаштувань (SharedPreferences)
  final settingsRepository = await SettingsRepository.create();
  // дані саду в Cloud Firestore (users/{uid}/plots, plants, tasks);
  // офлайн-кеш Firestore увімкнений за замовчуванням на Android
  final gardenRepository = FirestoreGardenRepository();
  // файли (фото) — у Supabase Storage через REST API (dio)
  final StorageRepository storageRepository = SupabaseConfig.isConfigured
      ? SupabaseStorageRepository()
      : const UnavailableStorageRepository();

  // локальні нагадування про роботи (FR-12)
  final reminderService = await LocalReminderService.create();

  runApp(
    AppScope(
      authRepository: authRepository,
      gardenRepository: gardenRepository,
      storageRepository: storageRepository,
      reminderService: reminderService,
      settingsRepository: settingsRepository,
      analytics: analytics,
      crashReporter: crashReporter,
      child: const GardenPlanApp(),
    ),
  );
}
