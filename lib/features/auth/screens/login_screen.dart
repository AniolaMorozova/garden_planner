import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/feature_snackbar.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/text_divider.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../bloc/auth_form_bloc.dart';

/// екран входу (FR-02)
/// BlocProvider створює AuthFormBloc саме для цього екрана
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthFormBloc(context.read<AuthRepository>()),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  // ключ форми створюємо один раз у стані, а не в build()
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _credentialsError; // помилка від сервера під полем пароля

  @override
  void initState() {
    super.initState();
    // остання пошта зі SharedPreferences (вимога 4)
    _emailController.text = context.read<SettingsCubit>().state.lastEmail;
  }

  // звільняємо ресурси контролерів, щоб не було витоку памʼяті
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onLoginPressed() {
    FocusScope.of(context).unfocus(); // ховаємо клавіатуру
    setState(() => _credentialsError = null);

    // 1. локальна валідація: формат пошти і непорожній пароль
    if (!_formKey.currentState!.validate()) return;

    // 2. надсилаємо подію в BLoC, далі він сам звернеться до firebase
    context.read<AuthFormBloc>().add(
          LoginSubmitted(_emailController.text.trim(), _passwordController.text),
        );
  }

  /// реакція на стан BLoC: показати помилку (успіх обробляє AuthGate)
  void _onStateChanged(BuildContext context, AuthFormState state) {
    if (state is AuthFormFailure) {
      setState(() {
        if (state.failure.isWrongCredentials) {
          _credentialsError = state.failure.message;
        }
      });
      showAppSnackBar(context, state.failure.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // BlocConsumer: listener — показати помилку, builder — перемалювати кнопку
    return BlocConsumer<AuthFormBloc, AuthFormState>(
      listener: _onStateChanged,
      builder: (context, state) {
        final isLoading = state is AuthFormLoading;
        return _buildForm(context, textTheme, isLoading);
      },
    );
  }

  Widget _buildForm(BuildContext context, TextTheme textTheme, bool isLoading) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.large),
            // ConstrainedBox обмежує ширину форми на широких екранах
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              // Form обʼєднує поля, щоб перевірити їх одним validate()
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    // stretch — дочірні віджети на всю ширину колонки
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Вхід',
                        textAlign: TextAlign.center,
                        style: textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (appFlavor == 'dev')
                        Text(
                          'GardenPlan · DEV',
                          textAlign: TextAlign.center,
                          style: textTheme.labelLarge,
                        ),
                      const SizedBox(height: AppSpacing.small),
                      Text(
                        'Увійдіть, щоб продовжити планування',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppTextField(
                        label: 'Електронна пошта',
                        controller: _emailController,
                        hintText: 'name@example.com',
                        keyboardType: TextInputType.emailAddress, // клавіатура з @
                        textInputAction: TextInputAction.next, // «далі» → до пароля
                        autofillHints: const [AutofillHints.email],
                        enabled: !isLoading,
                        validator: Validators.email,
                        // підсвічуємо і пошту, якщо дані входу неправильні
                        errorText: _credentialsError == null ? null : '',
                        onChanged: (_) => _clearServerError(),
                      ),
                      const SizedBox(height: AppSpacing.large),
                      AppTextField(
                        label: 'Пароль',
                        controller: _passwordController,
                        isPassword: true,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        enabled: !isLoading,
                        validator: Validators.loginPassword,
                        errorText: _credentialsError,
                        onChanged: (_) => _clearServerError(),
                        onFieldSubmitted: (_) => _onLoginPressed(),
                      ),
                      const SizedBox(height: AppSpacing.large),
                      PrimaryButton(
                        label: 'Увійти',
                        isLoading: isLoading,
                        onPressed: _onLoginPressed,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          // pushNamed — кладемо екран ПОВЕРХ входу,
                          // «Назад» поверне сюди; передаємо введену пошту
                          onPressed: isLoading
                              ? null
                              : () => Navigator.of(context).pushNamed(
                                    AppRoutes.forgotPassword,
                                    arguments: _emailController.text.trim(),
                                  ),
                          child: const Text('Забули пароль?'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.small),
                      const TextDivider(text: 'або'),
                      const SizedBox(height: AppSpacing.medium),
                      SecondaryButton(
                        label: 'Створити обліковий запис',
                        onPressed: isLoading
                            ? null
                            : () => Navigator.of(context)
                                .pushNamed(AppRoutes.register),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// щойно користувач змінює дані, серверна помилка зникає
  void _clearServerError() {
    if (_credentialsError != null) setState(() => _credentialsError = null);
  }
}
