import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_dropdown_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/di/app_dependencies.dart';
import '../../../core/services/image_picker_service.dart';
import '../../../core/widgets/feature_snackbar.dart';
import '../../../core/widgets/form_buttons.dart';
import '../../../data/models/plot.dart';
import '../../../data/repositories/plots_repository.dart';
import '../../../data/repositories/storage/storage_repository.dart';
import '../../editor/bloc/editor_bloc.dart';
import '../../editor/bloc/plot_editor_bloc.dart';
import '../../garden/garden_actions.dart';
import '../../media/cubit/photo_upload_cubit.dart';
import '../../media/widgets/photo_upload_field.dart';

/// створення та редагування ділянки (FR-06)
/// якщо в аргументах маршруту є Plot — режим редагування, інакше — нова
/// збереженням керує PlotEditorBloc, фото — PhotoUploadCubit (ЛР №6)
class PlotFormScreen extends StatelessWidget {
  const PlotFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final editing = args is Plot ? args : null;
    final uid = context.auth.currentUser?.uid ?? 'anonymous';
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => PlotEditorBloc(context.read<PlotsRepository>()),
        ),
        BlocProvider(
          create: (context) => PhotoUploadCubit(
            storage: context.read<StorageRepository>(),
            picker: context.read<ImagePickerService>(),
            folder: '$uid/plots',
            initialUrl: editing?.photoUrl,
          ),
        ),
      ],
      child: _PlotForm(editing: editing),
    );
  }
}

class _PlotForm extends StatefulWidget {
  const _PlotForm({required this.editing});

  final Plot? editing;

  @override
  State<_PlotForm> createState() => _PlotFormState();
}

class _PlotFormState extends State<_PlotForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _areaController = TextEditingController();
  final _notesController = TextEditingController();

  Plot? _editing; // null — створюємо нову ділянку
  PlotType? _type;
  Lighting _lighting = Lighting.sun;

  @override
  void initState() {
    super.initState();
    // заповнюємо поля даними ділянки, яку редагуємо
    final plot = widget.editing;
    if (plot != null) {
      _editing = plot;
      _nameController.text = plot.name;
      _areaController.text = plot.areaLabel.replaceAll(' м²', '');
      _notesController.text = plot.notes;
      _type = plot.type;
      _lighting = plot.lighting;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onSave() {
    FocusScope.of(context).unfocus();
    final editor = context.read<PlotEditorBloc>();
    final photo = context.read<PhotoUploadCubit>().state;
    if (editor.state.isSaving) return;
    if (photo.isBusy) {
      showAppSnackBar(context, 'Зачекайте, фото ще завантажується');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final plot = Plot(
      id: _editing?.id ?? '', // для нової ділянки id видасть Firestore
      name: _nameController.text.trim(),
      area: double.parse(_areaController.text.trim().replaceAll(',', '.')),
      type: _type!,
      lighting: _lighting,
      notes: _notesController.text.trim(),
      photoUrl: photo.photoUrl,
    );
    // подія для PlotEditorBloc: створення або оновлення в репозиторії
    editor.add(_editing == null
        ? EditorCreateRequested<Plot>(plot)
        : EditorUpdateRequested<Plot>(plot));
  }

  /// реакція на результат збереження
  void _onEditorState(BuildContext context, EditorState<Plot> state) {
    switch (state) {
      case EditorCreateSuccess<Plot>():
        showAppSnackBar(context, 'Ділянку додано');
        Navigator.of(context).pop();
      case EditorUpdateSuccess<Plot>(:final item):
        // старе фото більше не потрібне — видаляємо файл зі сховища
        final oldUrl = _editing?.photoUrl;
        if (oldUrl != null && oldUrl != item.photoUrl) {
          context.read<StorageRepository>().deleteByUrl(oldUrl);
        }
        showAppSnackBar(context, 'Зміни збережено');
        Navigator.of(context).pop();
      case EditorFailure<Plot>(:final message):
        showAppSnackBar(context, message);
      default:
        break;
    }
  }

  Future<void> _onDelete() async {
    final deleted = await GardenActions.deletePlot(context, _editing!);
    if (deleted && mounted) {
      // закриваємо форму і екран перегляду видаленої ділянки
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _editing != null;
    final isSaving = context
        .select((PlotEditorBloc bloc) => bloc.state.isSaving);

    return BlocListener<PlotEditorBloc, EditorState<Plot>>(
      listener: _onEditorState,
      child: Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Редагування ділянки' : 'Нова ділянка'),
        actions: [
          IconButton(
            tooltip: 'Зберегти',
            icon: const Icon(Icons.check, color: AppColors.primary),
            onPressed: isSaving ? null : _onSave,
          ),
        ],
        // індикатор збереження в Firestore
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
              // фото ділянки: камера / галерея -> хмарне сховище (FR-11)
              const PhotoUploadField(),
              const SizedBox(height: AppSpacing.large),
              AppTextField(
                label: 'Назва ділянки',
                controller: _nameController,
                hintText: 'Наприклад, Теплиця',
                textInputAction: TextInputAction.next,
                validator: Validators.title,
              ),
              const SizedBox(height: AppSpacing.large),
              // площа і тип в одному рядку, як на макеті
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Площа, м²',
                      controller: _areaController,
                      hintText: '12',
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      validator: Validators.area,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.normal),
                  Expanded(
                    child: AppDropdownField<PlotType>(
                      label: 'Тип',
                      hintText: 'Оберіть тип',
                      value: _type,
                      items: PlotType.values,
                      itemLabel: (t) => t.label,
                      onChanged: (value) => setState(() => _type = value),
                      validator: Validators.selected('Вкажіть тип'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.large),
              const Text('Освітлення',
                  style: TextStyle(
                      color: AppColors.labelGreen, fontWeight: FontWeight.w600)),
              const SizedBox(height: AppSpacing.small),
              // ChoiceChip — вибір одного з трьох варіантів
              Wrap(
                spacing: AppSpacing.small,
                children: [
                  for (final l in Lighting.values)
                    ChoiceChip(
                      label: Text(l.label),
                      selected: _lighting == l,
                      onSelected: (_) => setState(() => _lighting = l),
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
                  child: const Text('Видалити ділянку'),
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
