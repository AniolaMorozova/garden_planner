import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/auth_repository.dart';
import '../services/analytics_service.dart';
import '../services/crash_reporter.dart';

/// короткі геттери до сервісів, які надає RepositoryProvider у main.dart:
/// context.auth, context.analytics, context.crash
/// `context.read<T>()` бере обʼєкт з дерева віджетів без підписки на зміни
extension AppDependenciesX on BuildContext {
  AuthRepository get auth => read<AuthRepository>();
  AnalyticsService get analytics => read<AnalyticsService>();
  CrashReporter get crash => read<CrashReporter>();
}
