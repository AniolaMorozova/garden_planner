import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garden_planner/app.dart';
import 'package:garden_planner/core/services/analytics_service.dart';
import 'package:garden_planner/core/services/crash_reporter.dart';
import 'package:garden_planner/core/utils/validators.dart';
import 'package:garden_planner/data/repositories/mock_garden_repository.dart';
import 'package:garden_planner/data/repositories/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';

/// застосунок з фейковими репозиторіями замість firebase
Future<Widget> buildTestApp(FakeAuthRepository auth) async {
  // SharedPreferences у тестах працює в памʼяті
  SharedPreferences.setMockInitialValues({});
  return AppScope(
    authRepository: auth,
    gardenRepository: MockGardenRepository(delay: Duration.zero),
    settingsRepository: await SettingsRepository.create(),
    analytics: const AnalyticsService.disabled(),
    crashReporter: const CrashReporter.disabled(),
    child: const GardenPlanApp(),
  );
}

void main() {
  group('Validators', () {
    test('пошта', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('anna@'), isNotNull);
      expect(Validators.email('anna@example.com'), isNull);
    });

    test('новий пароль', () {
      expect(Validators.newPassword('short1'), isNotNull); // < 8
      expect(Validators.newPassword('onlyletters'), isNotNull); // без цифр
      expect(Validators.newPassword('garden123'), isNull);
    });

    test('площа ділянки', () {
      expect(Validators.area(''), isNotNull);
      expect(Validators.area('abc'), isNotNull);
      expect(Validators.area('-5'), isNotNull);
      expect(Validators.area('12,5'), isNull);
    });
  });

  testWidgets('без сеансу відкривається екран входу', (tester) async {
    await tester.pumpWidget(await buildTestApp(FakeAuthRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Вхід'), findsOneWidget);
    expect(find.text('Увійти'), findsOneWidget);
  });

  testWidgets('порожня форма входу показує помилки валідації', (tester) async {
    await tester.pumpWidget(await buildTestApp(FakeAuthRepository()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Увійти'));
    await tester.tap(find.text('Увійти'));
    await tester.pump();

    expect(find.text('Введіть електронну пошту'), findsOneWidget);
    expect(find.text('Введіть пароль'), findsOneWidget);
  });

  testWidgets('неправильний пароль показує зрозуміле повідомлення',
      (tester) async {
    await tester.pumpWidget(await buildTestApp(FakeAuthRepository()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'anna@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong999');
    await tester.ensureVisible(find.text('Увійти'));
    await tester.tap(find.text('Увійти'));
    await tester.pumpAndSettle();

    expect(
      find.text('Не вдалося увійти. Перевірте email і пароль'),
      findsWidgets,
    );
    expect(find.text('Швидкі дії'), findsNothing);
  });

  testWidgets('після входу видно головний екран і вкладку «Ділянки»',
      (tester) async {
    await tester.pumpWidget(await buildTestApp(FakeAuthRepository()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'anna@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'garden123');
    await tester.ensureVisible(find.text('Увійти'));
    await tester.tap(find.text('Увійти'));
    await tester.pumpAndSettle();

    expect(find.text('Швидкі дії'), findsOneWidget);
    expect(find.text('Привіт, Анно!'), findsOneWidget);

    // перехід на вкладку «Ділянки» — список із захардкоджених даних
    await tester.tap(find.text('Ділянки').last);
    await tester.pumpAndSettle();
    expect(find.text('Теплиця'), findsWidgets);
  });
}
