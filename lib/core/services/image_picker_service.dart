import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// вибране зображення: байти файлу і його тип
class PickedImage {
  const PickedImage({required this.bytes, required this.contentType});
  final Uint8List bytes;
  final String contentType;

  String get extension => contentType == 'image/png' ? 'png' : 'jpg';
}

/// вибір фото з камери або галереї через плагін image_picker (FR-11)
/// системний діалог дозволу на камеру плагін показує сам
class ImagePickerService {
  ImagePickerService([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// максимальний розмір файлу після стиснення
  static const int maxBytes = 5 * 1024 * 1024;

  /// повертає null, якщо користувач нічого не вибрав
  Future<PickedImage?> pick({required bool fromCamera}) async {
    final file = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      // стиснення на пристрої: менша роздільність і якість JPEG 80 %
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final isPng = file.name.toLowerCase().endsWith('.png');
    return PickedImage(
      bytes: bytes,
      contentType: isPng ? 'image/png' : 'image/jpeg',
    );
  }
}
