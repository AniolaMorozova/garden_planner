import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_settings.dart';
import '../../../data/repositories/settings_repository.dart';

/// Cubit — спрощений BLoC без подій: замість подій звичайні методи,
/// які викликають emit() з новим станом
/// тут стан — налаштування, що зберігаються в SharedPreferences (вимога 4)
class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit(this._repository) : super(_repository.load());

  final SettingsRepository _repository;

  Future<void> setNotificationsEnabled(bool value) async {
    emit(state.copyWith(notificationsEnabled: value));
    await _repository.setNotificationsEnabled(value);
  }

  Future<void> setDefaultReminderMinutes(int minutes) async {
    emit(state.copyWith(defaultReminderMinutes: minutes));
    await _repository.setDefaultReminderMinutes(minutes);
  }

  Future<void> setShowCompletedTasks(bool value) async {
    emit(state.copyWith(showCompletedTasks: value));
    await _repository.setShowCompletedTasks(value);
  }

  /// запамʼятовуємо пошту після успішного входу
  Future<void> rememberEmail(String email) async {
    emit(state.copyWith(lastEmail: email));
    await _repository.setLastEmail(email);
  }

  /// «Забути пошту» на екрані налаштувань
  Future<void> forgetEmail() async {
    emit(state.copyWith(lastEmail: ''));
    await _repository.clearLastEmail();
  }
}
