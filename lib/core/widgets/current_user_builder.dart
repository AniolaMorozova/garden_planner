import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/app_user.dart';
import '../../features/auth/bloc/auth_bloc.dart';

/// перебудовує частину екрана щоразу, коли змінюються дані користувача
/// (вхід, нове імʼя чи фото) — дані беруться зі стану AuthBloc
class CurrentUserBuilder extends StatelessWidget {
  const CurrentUserBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, AppUser user) builder;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final user = state.user;
        // після виходу екран ще мить на екрані — нічого не малюємо
        if (user == null) return const SizedBox.shrink();
        return builder(context, user);
      },
    );
  }
}
