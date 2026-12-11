// інтеграційний тест лабораторної №5: проходить нові екрани (ділянки,
// рослини, календар, форми, налаштування) на емуляторі з реальним
// firebase auth і робить скриншоти для звіту
// запуск: scripts\lab5_run.ps1
// тест друкує в лог позначку GP_SHOT:<назва>, а скрипт у цю мить
// знімає екран емулятора через adb screencap

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garden_planner/app.dart';
import 'package:garden_planner/core/router/app_routes.dart';
import 'package:garden_planner/core/services/analytics_service.dart';
import 'package:garden_planner/core/services/crash_reporter.dart';
import 'package:garden_planner/data/repositories/firebase_auth_repository.dart';
import 'package:garden_planner/data/repositories/mock_garden_repository.dart';
import 'package:garden_planner/data/repositories/settings_repository.dart';
import 'package:garden_planner/features/plots/widgets/plot_card.dart';
import 'package:garden_planner/firebase_options.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final stamp = DateTime.now().millisecondsSinceEpoch;
  final email = 'aniola.best.lviv+gp5$stamp@gmail.com';
  const password = 'Garden2026';

  testWidgets('лабораторна 5: екрани та керування станом',
      timeout: const Timeout(Duration(minutes: 15)), (tester) async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await FirebaseAuth.instance.signOut(); // починаємо без сеансу

    final analytics = AnalyticsService(FirebaseAnalytics.instance);
    final crashReporter = CrashReporter(FirebaseCrashlytics.instance);
    await tester.pumpWidget(
      AppScope(
        authRepository: FirebaseAuthRepository(
          analytics: analytics,
          crashReporter: crashReporter,
        ),
        gardenRepository: MockGardenRepository(),
        settingsRepository: await SettingsRepository.create(),
        analytics: analytics,
        crashReporter: crashReporter,
        child: const GardenPlanApp(),
      ),
    );

    var shotIndex = 0;

    /// просить скрипт зняти екран і тримає його незмінним ~3 секунди
    Future<void> shot(String name) async {
      await tester.pump(const Duration(milliseconds: 700));
      shotIndex++;
      final id = shotIndex.toString().padLeft(2, '0');
      debugPrint('GP_SHOT:${id}_$name');
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    /// чекає віджет; якщо не дочекались — попередження і далі
    Future<bool> waitFor(Finder finder, {int seconds = 20}) async {
      final end = DateTime.now().add(Duration(seconds: seconds));
      while (finder.evaluate().isEmpty) {
        if (DateTime.now().isAfter(end)) {
          debugPrint('GP_WARN: not found $finder');
          return false;
        }
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.pump(const Duration(milliseconds: 300));
      return true;
    }

    Future<void> tapFinder(Finder finder) async {
      // елемент ще не намальований (нижче екрана) — прокручуємо до нього
      if (finder.evaluate().isEmpty &&
          find.byType(Scrollable).evaluate().isNotEmpty) {
        try {
          await tester.scrollUntilVisible(finder, 250,
              scrollable: find.byType(Scrollable).last, maxScrolls: 15);
        } catch (_) {}
      }
      if (finder.evaluate().isEmpty) {
        debugPrint('GP_WARN: nothing to tap $finder');
        return;
      }
      await tester.ensureVisible(finder.last);
      await tester.pump();
      await tester.tap(finder.last, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 400));
    }

    Future<void> tapText(String text) => tapFinder(find.text(text));

    Finder field(String label) => find.widgetWithText(TextFormField, label);

    Future<void> enter(String label, String text) async {
      if (field(label).evaluate().isEmpty) return;
      await tester.ensureVisible(field(label));
      await tester.enterText(field(label), text);
      await tester.pump();
    }

    /// відкрити випадний список (за підказкою або значенням) і вибрати пункт
    Future<void> choose(String currentText, String item) async {
      await tapText(currentText);
      await tester.pump(const Duration(milliseconds: 600));
      await tapText(item);
      await tester.pump(const Duration(milliseconds: 600));
    }

    /// системна кнопка «Назад» (закриває верхній екран)
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    Future<void> hideKeyboard() async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 500));
    }

    // ---------- 1. реєстрація (AuthFormBloc) і головний екран ----------
    await waitFor(find.text('Увійдіть, щоб продовжити планування'));
    await tapText('Створити обліковий запис');
    await waitFor(find.text('Створіть обліковий запис'));
    await enter('Імʼя та прізвище', 'Анна Морозова');
    await enter('Електронна пошта', email);
    await enter('Пароль', password);
    await enter('Повторіть пароль', password);
    await hideKeyboard();
    await tapFinder(find.byType(Checkbox));
    await tapText('Зареєструватися');
    await waitFor(find.text('Швидкі дії'), seconds: 30);
    await waitFor(find.text('Полив томатів'));
    await shot('home');

    // ---------- 2. ділянки: список, фільтр, пошук ----------
    await tapText('Ділянки');
    await waitFor(find.text('Пошук ділянок'));
    await waitFor(find.byType(PlotCard));
    await shot('plots_list');

    await tapFinder(find.widgetWithText(ChoiceChip, 'Сад'));
    await shot('plots_filter_type');
    await tapFinder(find.widgetWithText(ChoiceChip, 'Усі'));

    await tester.enterText(
        find.widgetWithText(TextField, 'Пошук ділянок'), 'сад');
    await tester.pump(const Duration(milliseconds: 500));
    await shot('plots_search');
    await tester.enterText(find.widgetWithText(TextField, 'сад'), '');
    await hideKeyboard();

    // ---------- 3. перегляд ділянки (CustomScrollView) ----------
    await tapFinder(find.widgetWithText(PlotCard, 'Теплиця'));
    await waitFor(find.textContaining('Рослини ('));
    await shot('plot_details');
    if (find.byType(CustomScrollView).evaluate().isNotEmpty) {
      await tester.drag(
          find.byType(CustomScrollView).last, const Offset(0, -500));
    }
    await tester.pump(const Duration(milliseconds: 600));
    await shot('plot_details_scrolled');
    await back();

    // ---------- 4. створення ділянки з валідацією ----------
    await tapFinder(find.byTooltip('Нова ділянка'));
    await waitFor(find.text('Площа, м²'));
    await tapText('Зберегти');
    await tester.pump(const Duration(milliseconds: 500));
    await shot('plot_form_validation');

    await enter('Назва ділянки', 'Ягідник');
    await enter('Площа, м²', '25');
    await hideKeyboard();
    await choose('Оберіть тип', 'Сад');
    await tapText('Півтінь');
    await shot('plot_form_filled');
    await tapText('Зберегти');
    await waitFor(find.text('Ділянку додано'));
    await shot('plots_after_add');

    // ---------- 5. редагування і видалення ділянки ----------
    await tapFinder(find.descendant(
      of: find.widgetWithText(PlotCard, 'Ягідник'),
      matching: find.byIcon(Icons.more_vert),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    await tapText('Редагувати');
    await waitFor(find.text('Редагування ділянки'));
    await shot('plot_form_edit');
    await enter('Назва ділянки', 'Ягідник біля паркану');
    await hideKeyboard();
    await tapText('Зберегти');
    await waitFor(find.text('Зміни збережено'));

    await tapFinder(find.descendant(
      of: find.widgetWithText(PlotCard, 'Ягідник біля паркану'),
      matching: find.byIcon(Icons.more_vert),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    await tapText('Видалити');
    await waitFor(find.text('Видалити ділянку?'));
    await shot('plot_delete_dialog');
    await tapFinder(find.widgetWithText(FilledButton, 'Видалити'));
    await waitFor(find.textContaining('видалено'));
    await shot('plots_after_delete');

    // ---------- 6. рослини: сітка, фільтр, форма ----------
    await tapText('Рослини');
    await waitFor(find.text('Пошук рослин'));
    await shot('plants_grid');
    await tapFinder(find.widgetWithText(ChoiceChip, 'Плодоносить'));
    await shot('plants_filter');
    await tapFinder(find.widgetWithText(ChoiceChip, 'Усі'));

    // список будує лише видимі картки, тому знаходимо томат пошуком
    await tester.enterText(
        find.widgetWithText(TextField, 'Пошук рослин'), 'Томат');
    await hideKeyboard();
    await tapText('Томат «Бичаче серце»');
    await waitFor(find.text('Редагування рослини'));
    await shot('plant_form_edit');
    await back();
    await tester.enterText(find.widgetWithText(TextField, 'Томат'), '');
    await hideKeyboard();

    await tapFinder(find.byTooltip('Нова рослина'));
    await waitFor(find.text('Назва рослини'));
    await enter('Назва рослини', 'Базилік');
    await hideKeyboard();
    await choose('Оберіть ділянку', 'Теплиця');
    await shot('plant_form_new');
    await tapText('Зберегти');
    await waitFor(find.text('Рослину додано'));
    await shot('plants_after_add');

    // ---------- 7. календар і роботи ----------
    await tapText('Календар');
    await waitFor(find.text('Календар робіт'));
    await shot('calendar');

    await tapFinder(find.byTooltip('Нова робота'));
    await waitFor(find.text('Назва роботи'));
    await enter('Назва роботи', 'Підвʼязування томатів');
    await hideKeyboard();
    await tapFinder(find.widgetWithText(ChoiceChip, 'Інше'));
    await choose('Оберіть ділянку', 'Теплиця');
    await shot('task_form_new');
    await tapText('Зберегти');
    await waitFor(find.text('Роботу заплановано'));
    await shot('calendar_after_add');

    await tapText('Підвʼязування томатів');
    await waitFor(find.text('Редагування роботи'));
    await shot('task_form_edit');
    await back();

    // ---------- 8. головний екран: відмітка роботи ----------
    await tapText('Головна');
    await waitFor(find.text('Швидкі дії'));
    if (find.byType(Checkbox).evaluate().length > 1) {
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pump(const Duration(milliseconds: 500));
    }
    await shot('home_task_done');

    // ---------- 9. профіль і налаштування (SharedPreferences) ----------
    Navigator.of(tester.element(find.text('Швидкі дії')))
        .pushNamed(AppRoutes.profile);
    await waitFor(find.text('Змінити пароль'));
    await shot('profile_stats');
    await tapText('Сповіщення та налаштування');
    await waitFor(find.text('Налаштування'));
    await tapText('Показувати виконані роботи');
    await shot('settings');
    await back();

    // ---------- 10. вихід: пошта запамʼятовується ----------
    await tapText('Вийти з облікового запису');
    await waitFor(find.text('Увійдіть, щоб продовжити планування'));
    await shot('login_remembered_email');
  });
}
