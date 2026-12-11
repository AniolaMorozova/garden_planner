import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/feature_snackbar.dart';
import '../../../core/widgets/network_photo.dart';
import '../../../core/widgets/photo_placeholder.dart';
import '../cubit/photo_upload_cubit.dart';

/// дія, вибрана в панелі «Фото»
enum PhotoSource { camera, gallery, remove }

/// нижня панель: Камера / Галерея / Видалити фото
Future<PhotoSource?> showPhotoSourceSheet(
  BuildContext context, {
  required bool hasPhoto,
}) =>
    showModalBottomSheet<PhotoSource>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Зробити фото камерою'),
              onTap: () => Navigator.pop(context, PhotoSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Вибрати з галереї'),
              onTap: () => Navigator.pop(context, PhotoSource.gallery),
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.error),
                title: const Text('Видалити фото',
                    style: TextStyle(color: AppColors.error)),
                onTap: () => Navigator.pop(context, PhotoSource.remove),
              ),
          ],
        ),
      ),
    );

/// виконує вибрану в панелі дію через PhotoUploadCubit
Future<void> pickPhotoFor(BuildContext context, PhotoUploadCubit cubit) async {
  final source = await showPhotoSourceSheet(
    context,
    hasPhoto: cubit.state.photoUrl != null,
  );
  switch (source) {
    case PhotoSource.camera:
      await cubit.pickAndUpload(fromCamera: true);
    case PhotoSource.gallery:
      await cubit.pickAndUpload(fromCamera: false);
    case PhotoSource.remove:
      cubit.remove();
    case null:
      break;
  }
}

/// блок фото у формах ділянки й рослини: показує завантажене фото,
/// індикатор завантаження та помилки; натиснення відкриває вибір джерела
class PhotoUploadField extends StatelessWidget {
  const PhotoUploadField({super.key});

  static const double _height = 160;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PhotoUploadCubit, PhotoUploadState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == PhotoStatus.failure && state.errorMessage != null) {
          showAppSnackBar(context, state.errorMessage!);
        } else if (state.status == PhotoStatus.uploaded) {
          showAppSnackBar(context, 'Фото завантажено у хмарне сховище');
        }
      },
      builder: (context, state) {
        final cubit = context.read<PhotoUploadCubit>();
        final onTap = state.isBusy ? null : () => pickPhotoFor(context, cubit);
        final url = state.photoUrl;

        final Widget content = url == null
            ? PhotoPlaceholder(onTap: onTap ?? () {})
            : GestureDetector(
                onTap: onTap,
                child: NetworkPhoto(
                  url: url,
                  height: _height,
                  width: double.infinity,
                  borderRadius: AppRadius.tile,
                ),
              );

        return Stack(
          children: [
            content,
            if (state.isBusy)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: Colors.white),
                      const SizedBox(height: AppSpacing.small),
                      Text(
                        state.status == PhotoStatus.uploading
                            ? 'Завантаження у сховище…'
                            : 'Вибір фото…',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            if (url != null && !state.isBusy)
              Positioned(
                right: AppSpacing.small,
                bottom: AppSpacing.small,
                child: FilledButton.tonalIcon(
                  onPressed: onTap,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Змінити'),
                ),
              ),
          ],
        );
      },
    );
  }
}
