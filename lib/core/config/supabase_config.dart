/// налаштування хмарного файлового сховища Supabase Storage (ЛР №6)
/// значення беруться з панелі Supabase: Project Settings → API
abstract final class SupabaseConfig {
  /// адреса проєкту, наприклад https://abcdefghijkl.supabase.co
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://YOUR_PROJECT_ID.supabase.co',
  );

  /// публічний anon-ключ (його можна зберігати в клієнтському застосунку,
  /// доступ обмежують політики Storage Policies)
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'YOUR_SUPABASE_ANON_KEY',
  );

  /// назва bucket для фото ділянок, рослин і профілю
  static const String photosBucket = 'garden-photos';

  /// чи заповнені налаштування (інакше завантаження фото вимкнене)
  static bool get isConfigured =>
      !url.contains('YOUR_PROJECT_ID') && !anonKey.startsWith('YOUR_');
}
