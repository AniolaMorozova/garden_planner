import 'dart:typed_data';

/// помилка роботи з хмарним сховищем, текст показується користувачу
class StorageFailure implements Exception {
  const StorageFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// контракт роботи з хмарним файловим сховищем (FR-11)
/// екрани і менеджери стану не знають, який сервіс використовується
abstract interface class StorageRepository {
  /// завантажує файл за шляхом [path] (наприклад, 'uid/plots/123.jpg')
  /// і повертає публічне посилання на нього
  Future<String> uploadFile({
    required Uint8List bytes,
    required String path,
    String contentType = 'image/jpeg',
  });

  /// видаляє файл за публічним посиланням (якщо файл з цього сховища)
  Future<void> deleteByUrl(String url);
}

/// заглушка, коли сховище не налаштоване (і для тестів)
class UnavailableStorageRepository implements StorageRepository {
  const UnavailableStorageRepository();

  @override
  Future<String> uploadFile({
    required Uint8List bytes,
    required String path,
    String contentType = 'image/jpeg',
  }) =>
      throw const StorageFailure(
          'Хмарне сховище не налаштоване (див. supabase_config.dart)');

  @override
  Future<void> deleteByUrl(String url) async {}
}
