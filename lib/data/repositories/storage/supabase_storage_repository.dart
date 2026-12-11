import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/supabase_config.dart';
import 'storage_repository.dart';

/// реалізація сховища через REST API Supabase Storage за допомогою dio
/// POST   /storage/v1/object/{bucket}/{path}        — завантаження файлу
/// DELETE /storage/v1/object/{bucket}/{path}        — видалення файлу
/// GET    /storage/v1/object/public/{bucket}/{path} — публічне посилання
class SupabaseStorageRepository implements StorageRepository {
  SupabaseStorageRepository({
    String baseUrl = SupabaseConfig.url,
    String anonKey = SupabaseConfig.anonKey,
    this.bucket = SupabaseConfig.photosBucket,
    Dio? dio,
  })  : _baseUrl = baseUrl,
        _dio = dio ??
            Dio(BaseOptions(
              baseUrl: '$baseUrl/storage/v1',
              connectTimeout: const Duration(seconds: 10),
              sendTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 15),
            )) {
    // інтерсептор додає ключ доступу до кожного запиту і логує відповіді
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        options.headers['apikey'] = anonKey;
        options.headers['Authorization'] = 'Bearer $anonKey';
        return handler.next(options);
      },
      onResponse: (response, handler) {
        debugPrint('Storage ${response.requestOptions.method} '
            '${response.requestOptions.path} -> ${response.statusCode}');
        return handler.next(response);
      },
      onError: (error, handler) {
        debugPrint('Storage error: ${error.response?.statusCode} '
            '${error.response?.data ?? error.message}');
        return handler.next(error);
      },
    ));
  }

  final String _baseUrl;
  final String bucket;
  final Dio _dio;

  @override
  Future<String> uploadFile({
    required Uint8List bytes,
    required String path,
    String contentType = 'image/jpeg',
  }) async {
    try {
      await _dio.post<dynamic>(
        '/object/$bucket/$path',
        // тіло запиту — «сирі» байти файлу потоком
        data: Stream<List<int>>.value(bytes),
        options: Options(headers: {
          Headers.contentTypeHeader: contentType,
          Headers.contentLengthHeader: bytes.length,
          'x-upsert': 'true', // перезаписати, якщо файл з такою назвою вже є
          'cache-control': '3600',
        }),
      );
      return publicUrl(path);
    } on DioException catch (e) {
      throw StorageFailure(_message(e));
    }
  }

  @override
  Future<void> deleteByUrl(String url) async {
    final prefix = publicUrl('');
    if (!url.startsWith(prefix)) return; // файл не з нашого bucket
    final path = url.substring(prefix.length);
    try {
      await _dio.delete<dynamic>('/object/$bucket/$path');
    } on DioException catch (_) {
      // невдале видалення старого фото не повинно заважати користувачу
    }
  }

  /// публічне посилання на файл у публічному bucket
  String publicUrl(String path) =>
      '$_baseUrl/storage/v1/object/public/$bucket/$path';

  /// зрозуміле повідомлення за типом помилки dio
  static String _message(DioException e) => switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          'Сервер довго не відповідає. Спробуйте ще раз',
        DioExceptionType.connectionError =>
          'Немає підключення до інтернету',
        DioExceptionType.badResponse => switch (e.response?.statusCode) {
            400 || 403 => 'Немає дозволу на завантаження файлу',
            413 => 'Файл завеликий (максимум 5 МБ)',
            _ => 'Помилка сервера (${e.response?.statusCode})',
          },
        _ => 'Не вдалося завантажити файл',
      };
}
