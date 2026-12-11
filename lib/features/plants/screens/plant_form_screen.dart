import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/uk_format.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_dropdown_field.dart';
import '../../../core/widgets/app_picker_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/di/app_dependencies.dart';
import '../../../core/services/image_picker_service.dart';
import '../../../core/widgets/feature_snackbar.dart';
import '../../../core/widgets/form_buttons.dart';
import '../../../data/models/plant.dart';
import '../../../data/repositories/plants_repository.dart';
import '../../../data/repositories/storage/storage_repository.dart';
import '../../editor/bloc/editor_bloc.dart';
import '../../editor/bloc/plant_editor_bloc.dart';
import '../../garden/bloc/garden_bloc.dart';
import '../../garden/garden_actions.dart';
import '../../media/cubit/photo_upload_cubit.dart';
import '../../media/widgets/photo_upload_field.dart';

/// створення, перегляд і редагування рослини (FR-07)
/// аргументи: Plant — редагування; String — id ділянки для нової рослини
/// збереженням керує PlantEditorBloc, фото — PhotoUploadCubit (ЛР №6)
class PlantFormScreen extends StatelessWidget {
  const PlantFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final uid = context.auth.currentUser?.uid ?? 'anonymous';
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => PlantEditorBloc(context.read<PlantsRepository>()),
        ),
        BlocProvider(
          create: (context) => PhotoUploadCubit(
            storage: context.read<StorageRepository>(),
            picker: context.read<ImagePickerService>(),
            folder: '$uid/plants',
            initialUrl: args is Plant ? args.photoUrl : null,
          ),
        ),
      ],
      child: _PlantForm(args: args),
    );
  }
}

class _PlantForm extends StatefulWidget {
  const _PlantForm({required this.args});

  /// Plant — редагування; String — id ділянки для нової рослини
  final Object? args;

  @override
  State<_PlantForm> createState() => _PlantFormState();
}

class _PlantFormState extends State<_PlantForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();

  Plant? _editing;
  String? _plotId;
  PlantStatus _status = PlantStatus.planted;
  DateTime? _plantedAt;

  @override
  void initState() {
    super.initState();
    final args = widget.args;
    if (args is Plant) {
      _editing = args;
      _nameController.text = args.name;
      _notesController.text = args.notes;
      _plotId = args.plotId;
      _status = args.status;
      _plantedAt = args.plantedAt;
    } else if (args is String) {
      _plotId = args; // нова рослина на вибраній ділянці
      _plantedAt = DateTime.now();
    } else {
      _plantedAt = DateTime.now();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// системний вибір дати
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _plantedAt ?? now,
      firstDate: DateTime(now.year - 30),
      lastDate: DateTime(now.year + 2),
      helpText: 'Дата посадки',
    );
    if (picked != null) setState(() => _plantedAt = picked);
  }

  void _onSave() {
    FocusScope.of(context).unfocus();
    final editor = context.read<PlantEditorBloc>();
    final photo = context.read<PhotoUploadCubit>().state;
    if (editor.state.isSaving) return;
    if (photo.isBusy) {
      showAppSnackBar(context, 'Зачекайте, фото ще завантажується');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final plant = Plant(
      id: _editing?.id ?? '', // для нової рослини id видасть Firestore
      plotId: _plotId!,
      name: _nameController.text.trim(),
      status: _status,
      plantedAt: _plantedAt,
      notes: _notesController.text.trim(),
      photoUrl: photo.photoUrl,
    );
    editor.add(_editing == null
        ? EditorCreateRequested<Plant>(plant)
        : EditorUpdateRequested<Plant>(plant));
  }

  /// реакція на результат збереження
  void _onEditorState(BuildContext context, EditorState<Plant> state) {
    switch (state) {
      case EditorCreateSuccess<Plant>():
        showAppSnackBar(context, 'Рослину додано');
        Navigator.of(context).pop();
      case EditorUpdateSuccess<Plant>(:final item):
        final oldUrl = _editing?.photoUrl;
        if (oldUrl != null && oldUrl != item.photoUrl) {
          context.read<StorageRepository>().deleteByUrl(oldUrl);
        }
        showAppSnackBar(context, 'Зміни збережено');
        Navigator.of(context).pop();
      case EditorFailure<Plant>(:final message):
        showAppSnackBar(context, message);
      default:
        break;
    }
  }

  Future<void> _onDelete() async {
    final deleted = await GardenActions.deletePlant(context, _editing!);
    if (deleted && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    // список ділянок для вибору беремо зі стану GardenBloc
    final plots = context.select((GardenBloc bloc) => bloc.state.plots);
    final isEditing = _editing != null;
    final isSaving =
        context.select((PlantEditorBloc bloc) => bloc.state.isSaving);

    return BlocListener<PlantEditorBloc, EditorState<Plant>>(
      listener: _onEditorState,
      child: Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Редагування рослини' : 'Нова рослина'),
        actions: [
          IconButton(
            tooltip: 'Зберегти',
            icon: const Icon(Icons.check, color: AppColors.primary),
            onPressed: isSaving ? null : _onSave,
          ),
        ],
        bottom: isSaving
            ? const PreferredSize(
                preferredSize: Size.fromHeight(3),
                child: LinearProgressIndicator(minHeight: 3),
              )
            : null,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.large),
            children: [
              // фото рослини: камера / галерея -> хмарне сховище (FR-11)
              const PhotoUploadField(),
              const SizedBox(height: AppSpacing.large),
              AppTextField(
                label: 'Назва рослини',
                controller: _nameController,
                hintText: 'Наприклад, Томат «Черрі»',
                textInputAction: TextInputAction.next,
                validator: Validators.title,
              ),
              const SizedBox(height: AppSpacing.large),
              AppDropdownField<String>(
                label: 'Ділянка',
                hintText: plots.isEmpty ? 'Спочатку додайте ділянку' : 'Оберіть ділянку',
                value: plots.any((p) => p.id == _plotId) ? _plotId : null,
                items: [for (final p in plots) p.id],
                itemLabel: (id) => plots.firstWhere((p) => p.id == id).name,
                onChanged: (value) => setState(() => _plotId = value),
                validator: Validators.selected('Оберіть ділянку'),
              ),
              const SizedBox(height: AppSpacing.large),
              // дата посадки і статус в одному рядку, як на макеті
              Row(
                children: [
                  Expanded(
                    child: AppPickerField(
                      label: 'Дата посадки',
                      valueText: _plantedAt == null
                          ? 'Не вказано'
                          : UkFormat.numericDate(_plantedAt!),
                      icon: Icons.calendar_today_outlined,
                      onTap: _pickDate,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.normal),
                  Expanded(
                    child: AppDropdownField<PlantStatus>(
                      label: 'Статус',
                      value: _status,
                      items: PlantStatus.values,
                      itemLabel: (s) => s.label,
                      onChanged: (value) =>
                          setState(() => _status = value ?? _status),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.large),
              AppTextField(
                label: 'Нотатки',
                controller: _notesController,
                hintText: 'Необовʼязково',
                maxLength: 200,
              ),
              const SizedBox(height: AppSpacing.large),
              FormButtons(onSave: _onSave),
              if (isEditing) ...[
                const SizedBox(height: AppSpacing.small),
                TextButton(
                  onPressed: _onDelete,
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  child: const Text('Видалити рослину'),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    );
  }
}
