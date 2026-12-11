import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/auth_failure.dart';
import '../../../data/repositories/auth_repository.dart';

// ======================= ПОДІЇ =======================

sealed class ProfileEvent {}

/// збереження імені та фото профілю
final class ProfileUpdateSubmitted extends ProfileEvent {
  ProfileUpdateSubmitted({required this.name, this.photoUrl});
  final String name;
  final String? photoUrl;
}

/// зміна пароля
final class PasswordChangeSubmitted extends ProfileEvent {
  PasswordChangeSubmitted({
    required this.currentPassword,
    required this.newPassword,
  });
  final String currentPassword;
  final String newPassword;
}

// ======================= СТАНИ =======================

sealed class ProfileState {}

final class ProfileInitial extends ProfileState {}

/// йде збереження
final class ProfileSaving extends ProfileState {}

/// зміни збережено
final class ProfileSaved extends ProfileState {}

final class ProfileFailure extends ProfileState {
  ProfileFailure(this.failure);
  final AuthFailure failure;
}

// ======================= BLoC =======================

/// керує редагуванням профілю і зміною пароля (вимога 3.2)
/// самі дані профілю (імʼя, пошта, фото) приходять з AuthBloc
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc(this._authRepository) : super(ProfileInitial()) {
    on<ProfileUpdateSubmitted>((event, emit) => _run(
          emit,
          () => _authRepository.updateProfile(
            name: event.name,
            photoUrl: event.photoUrl,
          ),
        ));
    on<PasswordChangeSubmitted>((event, emit) => _run(
          emit,
          () => _authRepository.changePassword(
            currentPassword: event.currentPassword,
            newPassword: event.newPassword,
          ),
        ));
  }

  final AuthRepository _authRepository;

  Future<void> _run(
    Emitter<ProfileState> emit,
    Future<void> Function() action,
  ) async {
    emit(ProfileSaving());
    try {
      await action();
      emit(ProfileSaved());
    } on AuthFailure catch (failure) {
      emit(ProfileFailure(failure));
    }
  }
}
