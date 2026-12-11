import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/auth_failure.dart';
import '../../../data/repositories/auth_repository.dart';

// ======================= ПОДІЇ =======================

sealed class AuthFormEvent {}

/// натиснули «Увійти»
final class LoginSubmitted extends AuthFormEvent {
  LoginSubmitted(this.email, this.password);
  final String email;
  final String password;
}

/// натиснули «Зареєструватися»
final class RegisterSubmitted extends AuthFormEvent {
  RegisterSubmitted(this.name, this.email, this.password);
  final String name;
  final String email;
  final String password;
}

/// натиснули «Надіслати посилання» (відновлення пароля)
final class PasswordResetRequested extends AuthFormEvent {
  PasswordResetRequested(this.email);
  final String email;
}

// ======================= СТАНИ =======================

sealed class AuthFormState {}

/// початковий стан: форма ще не надсилалась
final class AuthFormInitial extends AuthFormState {}

/// йде запит до firebase: показуємо індикатор, блокуємо кнопку
final class AuthFormLoading extends AuthFormState {}

/// запит успішний
final class AuthFormSuccess extends AuthFormState {}

/// помилка з повідомленням для користувача
final class AuthFormFailure extends AuthFormState {
  AuthFormFailure(this.failure);
  final AuthFailure failure;
}

// ======================= BLoC =======================

/// керує станом форм входу, реєстрації та відновлення пароля (3.1)
/// отримує репозиторій через конструктор — працює з інтерфейсом,
/// а не з firebase напряму
class AuthFormBloc extends Bloc<AuthFormEvent, AuthFormState> {
  AuthFormBloc(this._authRepository) : super(AuthFormInitial()) {
    on<LoginSubmitted>((event, emit) => _run(
          emit,
          () => _authRepository.signIn(
            email: event.email,
            password: event.password,
          ),
        ));
    on<RegisterSubmitted>((event, emit) => _run(
          emit,
          () => _authRepository.signUp(
            name: event.name,
            email: event.email,
            password: event.password,
          ),
        ));
    on<PasswordResetRequested>((event, emit) => _run(
          emit,
          () => _authRepository.sendPasswordResetEmail(email: event.email),
        ));
  }

  final AuthRepository _authRepository;

  /// спільна схема для всіх подій: завантаження -> успіх або помилка
  Future<void> _run(
    Emitter<AuthFormState> emit,
    Future<void> Function() action,
  ) async {
    emit(AuthFormLoading());
    try {
      await action();
      emit(AuthFormSuccess());
    } on AuthFailure catch (failure) {
      emit(AuthFormFailure(failure));
    }
  }
}
