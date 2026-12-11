import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/image_picker_service.dart';
import '../../../data/repositories/storage/storage_repository.dart';

enum PhotoStatus { idle, picking, uploading, uploaded, failure }

/// стан фото у формі: посилання на поточне фото і статус завантаження
class PhotoUploadState {
  const PhotoUploadState({
    this.status = PhotoStatus.idle,
    this.photoUrl,
    this.errorMessage,
  });

  final PhotoStatus status;
  final String? photoUrl; // null — фото немає
  final String? errorMessage;

  bool get isBusy =>
      status == PhotoStatus.picking || status == PhotoStatus.uploading;

  PhotoUploadState copyWith({
    PhotoStatus? status,
    String? photoUrl,
    bool clearPhoto = false,
    String? errorMessage,
  }) =>
      PhotoUploadState(
        status: status ?? this.status,
        photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
        errorMessage: errorMessage,
      );
}

/// керує вибором фото і його завантаженням у хмарне сховище (FR-11)
/// [folder] — папка в bucket, наприклад '{uid}/plots'
class PhotoUploadCubit extends Cubit<PhotoUploadState> {
  PhotoUploadCubit({
    required this._storage,
    required this._picker,
    required this.folder,
    String? initialUrl,
  }) : super(PhotoUploadState(photoUrl: initialUrl));

  final StorageRepository _storage;
  final ImagePickerService _picker;
  final String folder;

  /// вибір фото з камери або галереї та завантаження в сховище
  Future<void> pickAndUpload({required bool fromCamera}) async {
    if (state.isBusy) return;
    emit(state.copyWith(status: PhotoStatus.picking));
    try {
      final image = await _picker.pick(fromCamera: fromCamera);
      if (image == null) {
        emit(state.copyWith(status: PhotoStatus.idle)); // скасовано
        return;
      }
      if (image.bytes.length > ImagePickerService.maxBytes) {
        emit(state.copyWith(
          status: PhotoStatus.failure,
          errorMessage: 'Фото завелике (максимум 5 МБ)',
        ));
        return;
      }
      emit(state.copyWith(status: PhotoStatus.uploading));
      final path =
          '$folder/${DateTime.now().millisecondsSinceEpoch}.${image.extension}';
      final url = await _storage.uploadFile(
        bytes: image.bytes,
        path: path,
        contentType: image.contentType,
      );
      emit(state.copyWith(status: PhotoStatus.uploaded, photoUrl: url));
    } on StorageFailure catch (e) {
      emit(state.copyWith(status: PhotoStatus.failure, errorMessage: e.message));
    } catch (_) {
      emit(state.copyWith(
        status: PhotoStatus.failure,
        errorMessage: 'Не вдалося отримати фото',
      ));
    }
  }

  /// вибрати готове посилання (наприклад, з набору зображень профілю)
  void useUrl(String? url) => emit(PhotoUploadState(
        status: PhotoStatus.idle,
        photoUrl: (url == null || url.isEmpty) ? null : url,
      ));

  /// прибрати фото із запису (файл видаляється після збереження)
  void remove() => emit(state.copyWith(status: PhotoStatus.idle, clearPhoto: true));
}
