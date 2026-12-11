/// іменовані маршрути (адреси екранів) застосунку
/// тут лише назви, відповідність «назва → екран» в app.dart
abstract final class AppRoutes {
  /// стартовий маршрут: AuthGate сам показує вхід або головний екран
  static const String root = '/';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String changePassword = '/change-password';
  static const String settings = '/settings';

  /// перегляд ділянки, arguments: id ділянки (String)
  static const String plotDetails = '/plot';

  /// форма ділянки, arguments: Plot для редагування або null для нової
  static const String plotForm = '/plot-form';

  /// форма рослини, arguments: Plant (редагування), String (id ділянки
  /// для нової рослини) або null
  static const String plantForm = '/plant-form';

  /// форма роботи, arguments: GardenTask (редагування), DateTime (дата
  /// для нової роботи), String (id ділянки для нової роботи) або null
  static const String taskForm = '/task-form';
}
