// інтеграційний тест лабораторної №6: реальні Firebase Auth, Cloud Firestore
// і Supabase Storage. Новий користувач створює ділянку, рослину й роботу
// з фото, редагує їх, а дані зберігаються в хмарі.
// запуск: scripts\lab6_screens.ps1 (ключі Supabase з файлу supabase.env)
// тест друкує позначку GP_SHOT:<назва>, а скрипт знімає екран через adb

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garden_planner/app.dart';
import 'package:garden_planner/core/config/supabase_config.dart';
import 'package:garden_planner/core/router/app_routes.dart';
import 'package:garden_planner/core/services/analytics_service.dart';
import 'package:garden_planner/core/services/crash_reporter.dart';
import 'package:garden_planner/core/services/image_picker_service.dart';
import 'package:garden_planner/core/services/reminder_service.dart';
import 'package:garden_planner/data/models/garden_task.dart';
import 'package:garden_planner/data/repositories/tasks_repository.dart';
import 'package:garden_planner/features/garden/bloc/garden_bloc.dart';
import 'package:garden_planner/data/repositories/firebase_auth_repository.dart';
import 'package:garden_planner/data/repositories/firestore/firestore_garden_repository.dart';
import 'package:garden_planner/data/repositories/settings_repository.dart';
import 'package:garden_planner/data/repositories/storage/storage_repository.dart';
import 'package:garden_planner/data/repositories/storage/supabase_storage_repository.dart';
import 'package:garden_planner/features/media/widgets/photo_upload_field.dart';
import 'package:garden_planner/firebase_options.dart';
import 'package:integration_test/integration_test.dart';

/// замість системної галереї повертає зображення з assets
/// (у тесті неможливо натиснути на фото в системному вікні вибору)
class AssetImagePicker extends ImagePickerService {
  AssetImagePicker(this.asset);
  final String asset;

  @override
  Future<PickedImage?> pick({required bool fromCamera}) async {
    final data = await rootBundle.load(asset);
    return PickedImage(
      bytes: data.buffer.asUint8List(),
      contentType: 'image/png',
    );
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final stamp = DateTime.now().millisecondsSinceEpoch;
  final email = 'aniola.best.lviv+gp6$stamp@gmail.com';
  const password = 'Garden2026';

  testWidgets('лабораторна 6: Firestore і хмарне сховище',
      timeout: const Timeout(Duration(minutes: 15)), (tester) async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await FirebaseAuth.instance.signOut();

    final analytics = AnalyticsService(FirebaseAnalytics.instance);
    final crashReporter = CrashReporter(FirebaseCrashlytics.instance);
    debugPrint('GP_INFO: supabase configured = ${SupabaseConfig.isConfigured}');

    // дозвіл на сповіщення видає скрипт через adb (системне вікно дозволу
    // тест натиснути не може), тому чекаємо, поки дозвіл зʼявиться
    final android = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    for (var i = 0; i < 30; i++) {
      if (await android?.areNotificationsEnabled() ?? true) break;
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    final reminders = await LocalReminderService.create();
    await tester.pumpWidget(
      AppScope(
        authRepository: FirebaseAuthRepository(
          analytics: analytics,
          crashReporter: crashReporter,
        ),
        gardenRepository: FirestoreGardenRepository(),
        storageRepository: SupabaseConfig.isConfigured
            ? SupabaseStorageRepository()
            : const UnavailableStorageRepository(),
        imagePicker: AssetImagePicker('assets/images/garden.png'),
        reminderService: reminders,
        settingsRepository: await SettingsRepository.create(),
        analytics: analytics,
        crashReporter: crashReporter,
        child: const GardenPlanApp(),
      ),
    );

    var shotIndex = 0;
    Future<void> shot(String name) async {
      await tester.pump(const Duration(milliseconds: 700));
      shotIndex++;
      final id = shotIndex.toString().padLeft(2, '0');
      debugPrint('GP_SHOT:${id}_$name');
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    Future<bool> waitFor(Finder finder, {int seconds = 25}) async {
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
      if (field(label).evaluate().isEmpty) {
        debugPrint('GP_WARN: no field $label');
        return;
      }
      await tester.ensureVisible(field(label));
      await tester.enterText(field(label), text);
      await tester.pump();
    }

    Future<void> choose(String currentText, String item) async {
      if (find.text(currentText).evaluate().isEmpty) return;
      await tapText(currentText);
      await tester.pump(const Duration(milliseconds: 600));
      await tapText(item);
      await tester.pump(const Duration(milliseconds: 600));
    }

    Future<void> hideKeyboard() async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 500));
    }

    /// фото у формі: панель вибору -> «галерея» -> завантаження у сховище
    Future<void> uploadPhoto(String sheetShot, String doneShot) async {
      await tapFinder(find.byType(PhotoUploadField));
      await waitFor(find.text('Вибрати з галереї'));
      await shot(sheetShot);
      await tapText('Вибрати з галереї');
      await waitFor(find.text('Фото завантажено у хмарне сховище'),
          seconds: 40);
      // даємо час завантажити фото за посиланням для показу
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await shot(doneShot);
    }

    // ---------- 1. реєстрація: новий користувач, порожній Firestore ----------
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
    await waitFor(find.text('Швидкі дії'), seconds: 40);
    debugPrint('GP_UID:${FirebaseAuth.instance.currentUser?.uid}');
    await tester.pump(const Duration(seconds: 2));
    await shot('home_empty');

    await tapText('Ділянки');
    await waitFor(find.text('Пошук ділянок'));
    await tester.pump(const Duration(seconds: 1));
    await shot('plots_empty');

    // ---------- 2. створення ділянки з фото (PlotEditorBloc + PhotoUploadCubit) ----------
    await tapFinder(find.byTooltip('Нова ділянка'));
    await waitFor(find.text('Площа, м²'));
    await uploadPhoto('plot_photo_sheet', 'plot_photo_uploaded');
    await enter('Назва ділянки', 'Теплиця');
    await enter('Площа, м²', '12');
    await hideKeyboard();
    await choose('Оберіть тип', 'Теплиця');
    await tapText('Півтінь');
    await shot('plot_form_filled');
    await tapFinder(find.byTooltip('Зберегти'));
    await waitFor(find.text('Ділянку додано'), seconds: 30);
    await tester.pump(const Duration(seconds: 2));
    await shot('plots_after_add');

    // друга ділянка без фото
    await tapFinder(find.byTooltip('Нова ділянка'));
    await waitFor(find.text('Площа, м²'));
    await enter('Назва ділянки', 'Город за будинком');
    await enter('Площа, м²', '40');
    await hideKeyboard();
    await choose('Оберіть тип', 'Город');
    await tapFinder(find.byTooltip('Зберегти'));
    await waitFor(find.text('Ділянку додано'), seconds: 30);
    await tester.pump(const Duration(seconds: 2));

    // ---------- 3. редагування ділянки (EditorUpdateRequested) ----------
    await tapFinder(find.byIcon(Icons.more_vert).first);
    await tester.pump(const Duration(milliseconds: 500));
    await tapText('Редагувати');
    await waitFor(find.text('Редагування ділянки'));
    await enter('Площа, м²', '15,5');
    await hideKeyboard();
    await shot('plot_form_edit');
    await tapFinder(find.byTooltip('Зберегти'));
    await waitFor(find.text('Зміни збережено'), seconds: 30);
    await tester.pump(const Duration(seconds: 1));
    await shot('plots_after_edit');

    // ---------- 4. рослина з фото ----------
    await tapText('Рослини');
    await waitFor(find.text('Пошук рослин'));
    await tapFinder(find.byTooltip('Нова рослина'));
    await waitFor(find.text('Назва рослини'));
    await uploadPhoto('plant_photo_sheet', 'plant_photo_uploaded');
    await enter('Назва рослини', 'Томат «Черрі»');
    await hideKeyboard();
    await choose('Оберіть ділянку', 'Теплиця');
    await shot('plant_form_new');
    await tapFinder(find.byTooltip('Зберегти'));
    await waitFor(find.text('Рослину додано'), seconds: 30);
    await tester.pump(const Duration(seconds: 2));
    await shot('plants_after_add');

    // ---------- 5. робота в календарі ----------
    await tapText('Календар');
    await waitFor(find.text('Календар робіт'));
    await tapFinder(find.byTooltip('Нова робота'));
    await waitFor(find.text('Назва роботи'));
    await enter('Назва роботи', 'Полив томатів');
    await hideKeyboard();
    await tapFinder(find.widgetWithText(ChoiceChip, 'Полив'));
    await choose('Оберіть ділянку', 'Теплиця');
    await shot('task_form_new');
    await tapFinder(find.byTooltip('Зберегти'));
    await waitFor(find.text('Роботу заплановано'), seconds: 30);
    await tester.pump(const Duration(seconds: 2));
    await shot('calendar_after_add');

    await tapText('Полив томатів');
    await waitFor(find.text('Редагування роботи'));
    await enter('Нотатки', 'Теплою водою, під корінь');
    await hideKeyboard();
    await shot('task_form_edit');
    await tapFinder(find.byTooltip('Зберегти'));
    await waitFor(find.text('Зміни збережено'), seconds: 30);

    // ---------- 6. головний екран: відмітка «виконано» в Firestore ----------
    await tapText('Головна');
    await waitFor(find.text('Швидкі дії'));
    await tester.pump(const Duration(seconds: 1));
    await shot('home_with_task');
    if (find.byType(Checkbox).evaluate().isNotEmpty) {
      await tester.tap(find.byType(Checkbox).first);
      await tester.pump(const Duration(seconds: 2));
    }
    await shot('home_task_done');

    // ---------- 7. фото профілю ----------
    Navigator.of(tester.element(find.text('Швидкі дії')))
        .pushNamed(AppRoutes.editProfile);
    await waitFor(find.text('Редагування профілю'));
    await tapText('Змінити фото');
    await waitFor(find.text('Вибрати з галереї'));
    await shot('profile_photo_sheet');
    await tapText('Вибрати з галереї');
    await waitFor(find.textContaining('Фото завантажено'), seconds: 40);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await shot('profile_photo_uploaded');
    await tapFinder(find.byTooltip('Зберегти'));
    await waitFor(find.text('Зміни збережено'), seconds: 30);
    await tester.pump(const Duration(seconds: 2));
    await shot('profile_after_save');

    // ---------- 8. нагадування (FR-12): робота через 31 хв, нагадати за 30 ----------
    final ctx = tester.element(find.byType(Scaffold).first);
    final garden = ctx.read<GardenBloc>().state;
    final plotId = garden.plots.firstWhere((p) => p.name == 'Теплиця').id;
    await ctx.read<TasksRepository>().addTask(GardenTask(
          id: '',
          title: 'Підживлення томатів',
          type: TaskType.feeding,
          plotId: plotId,
          dateTime: DateTime.now().add(const Duration(minutes: 31)),
          reminderMinutes: 30,
        ));
    await tester.pump(const Duration(seconds: 3));
    final pending = await FlutterLocalNotificationsPlugin()
        .pendingNotificationRequests();
    for (final r in pending) {
      debugPrint('GP_PENDING: id=${r.id} title=${r.title} body=${r.body}');
    }
    // чекаємо, поки Android покаже сповіщення (неточний режим: до ~2 хв)
    for (var i = 0; i < 150; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    debugPrint('GP_SHADE:notification');
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    debugPrint('GP_DONE');
  });
}
