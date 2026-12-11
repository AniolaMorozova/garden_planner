import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_user.dart';
import '../../../data/repositories/auth_repository.dart';

// ======================= ПОДІЇ (Events) =======================

/// подія — це «що сталося», BLoC на неї реагує
sealed class AuthEvent {}

/// firebase повідомив, що користувач змінився (вхід, вихід, нове імʼя)
final class AuthUserChanged extends AuthEvent {
  AuthUserChanged(this.user);
  final AppUser? user;
}

/// користувач натиснув «Вийти з облікового запису»
final class AuthLogoutRequested extends AuthEvent {}

// ======================= СТАН (State) =======================

enum AuthStatus { unknown, authenticated, unauthenticated }

/// стан сеансу: невідомо (ще перевіряємо) / увійшов / не увійшов
class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.isRestored = false,
  });

  final AuthStatus status;
  final AppUser? user;

  /// true, якщо firebase сам відновив збережений сеанс при запуску
  final bool isRestored;
}

// ======================= BLoC =======================

/// AuthBloc керує сеансом користувача (вимога 3.1):
/// слухає репозиторій і каже інтерфейсу, показати вхід чи головний екран
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._authRepository) : super(const AuthState()) {
    on<AuthUserChanged>(_onUserChanged);
    on<AuthLogoutRequested>(_onLogoutRequested);

    // кожна зміна користувача у firebase стає подією для BLoC
    _subscription = _authRepository.userChanges().listen(
          (user) => add(AuthUserChanged(user)),
        );
  }

  final AuthRepository _authRepository;
  late final StreamSubscription<AppUser?> _subscription;

  void _onUserChanged(AuthUserChanged event, Emitter<AuthState> emit) {
    final user = event.user;
    if (user == null) {
      emit(const AuthState(status: AuthStatus.unauthenticated));
      return;
    }
    emit(AuthState(
      status: AuthStatus.authenticated,
      user: user,
      // сеанс «відновлено», якщо до цього стан був ще невідомий
      isRestored: state.status == AuthStatus.unknown,
    ));
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    // новий стан прийде сам через userChanges -> AuthUserChanged(null)
    await _authRepository.signOut();
  }

  @override
  Future<void> close() {
    _subscription.cancel(); // відписуємось, щоб не було витоку памʼяті
    return super.close();
  }
}
