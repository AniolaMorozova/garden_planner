import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/feature_snackbar.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../data/models/app_user.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../bloc/profile_bloc.dart';
import '../../../core/services/image_picker_service.dart';
import '../../../data/repositories/storage/storage_repository.dart';
import '../../media/cubit/photo_upload_cubit.dart';
import '../widgets/photo_picker_sheet.dart';

/// редагування профілю: імʼя та фото (FR-04, FR-11)
class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ProfileBloc(context.read<AuthRepository>()),
      child: const _EditProfileView(),
    );
  }
}

class _EditProfileView extends StatefulWidget {
  const _EditProfileView();

  @override
  State<_EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<_EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  // late бо значення присвоюємо в initstate
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final AppUser? _user;

  String? _photoUrl; // вибране фото (ще не збережене)

  /// завантаження власного фото в хмарне сховище (ЛР №6)
  late final PhotoUploadCubit _photoCubit;
  bool _isUploading = false;

  // initstate викликається один раз, тут заповнюємо поля поточними даними
  @override
  void initState() {
    super.initState();
    // поточні дані профілю беремо зі стану AuthBloc
    _user = context.read<AuthBloc>().state.user;
    _nameController = TextEditingController(text: _user?.fullName ?? '');
    _emailController = TextEditingController(text: _user?.email ?? '');
    _photoUrl = _user?.photoUrl;
    _photoCubit = PhotoUploadCubit(
      storage: context.read<StorageRepository>(),
      picker: context.read<ImagePickerService>(),
      folder: '${_user?.uid ?? 'anonymous'}/avatar',
      initialUrl: _photoUrl,
    );
  }

  @override
  void dispose() {
    _photoCubit.close();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  bool get _hasChanges =>
      _nameController.text.trim() != (_user?.fullName ?? '') ||
      _photoUrl != _user?.photoUrl;

  /// вибір джерела: камера, галерея, готові зображення або видалення
  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<String>(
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
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Вибрати з галереї'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.collections_outlined),
              title: const Text('Готові зображення або посилання'),
              onTap: () => Navigator.pop(context, 'preset'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || source == null) return;

    if (source == 'preset') {
      final result = await showPhotoPickerSheet(context, currentUrl: _photoUrl);
      if (result == null) return; // панель закрили без вибору
      setState(() => _photoUrl = result == removePhotoResult ? null : result);
      return;
    }

    // камера або галерея -> стиснення -> Supabase Storage
    setState(() => _isUploading = true);
    await _photoCubit.pickAndUpload(fromCamera: source == 'camera');
    if (!mounted) return;
    final state = _photoCubit.state;
    setState(() {
      _isUploading = false;
      if (state.status == PhotoStatus.uploaded) _photoUrl = state.photoUrl;
    });
    if (state.status == PhotoStatus.failure && state.errorMessage != null) {
      showAppSnackBar(context, state.errorMessage!, isError: true);
    } else if (state.status == PhotoStatus.uploaded) {
      showAppSnackBar(context, 'Фото завантажено. Натисніть «Зберегти»');
    }
  }

  void _onSave() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (!_hasChanges) {
      Navigator.of(context).pop();
      return;
    }
    context.read<ProfileBloc>().add(ProfileUpdateSubmitted(
          name: _nameController.text,
          photoUrl: _photoUrl,
        ));
  }

  void _onStateChanged(BuildContext context, ProfileState state) {
    if (state is ProfileSaved) {
      showAppSnackBar(context, 'Зміни збережено');
      Navigator.of(context).pop();
    } else if (state is ProfileFailure) {
      showAppSnackBar(context, state.failure.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileBloc, ProfileState>(
      listener: _onStateChanged,
      builder: (context, state) => _buildForm(context, state is ProfileSaving),
    );
  }

  Widget _buildForm(BuildContext context, bool saving) {
    // поки фото завантажується, зберегти профіль не можна
    final isSaving = saving || _isUploading;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Редагування профілю'),
        actions: [
          // галочка зберегти, як на макетах форм з лаб 2
          IconButton(
            tooltip: 'Зберегти',
            icon: const Icon(Icons.check, color: AppColors.primary),
            onPressed: isSaving ? null : _onSave,
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.large),
            children: [
              Center(
                child: UserAvatar(
                  initials: _user?.initials ?? '?',
                  photoUrl: _photoUrl,
                  radius: 52,
                  onCameraTap: isSaving ? null : _pickPhoto,
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: isSaving ? null : _pickPhoto,
                  child: Text(_isUploading ? 'Завантаження фото…' : 'Змінити фото'),
                ),
              ),
              const SizedBox(height: AppSpacing.large),
              AppTextField(
                label: 'Імʼя та прізвище',
                controller: _nameController,
                textInputAction: TextInputAction.done,
                maxLength: Validators.maxNameLength,
                enabled: !isSaving,
                validator: Validators.name,
                onFieldSubmitted: (_) => _onSave(),
              ),
              const SizedBox(height: AppSpacing.large),
              // пошту змінювати не можна, тільки показуємо
              AppTextField(
                label: 'Електронна пошта',
                controller: _emailController,
                enabled: false,
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'Скасувати',
                      onPressed:
                          isSaving ? null : () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.normal),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Зберегти',
                      isLoading: isSaving,
                      onPressed: _onSave,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
