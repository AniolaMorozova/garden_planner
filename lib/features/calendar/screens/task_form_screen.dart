import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/uk_format.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_dropdown_field.dart';
import '../../../core/widgets/app_picker_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/feature_snackbar.dart';
import '../../../core/widgets/form_buttons.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/models/garden_task.dart';
import '../../../data/models/plant.dart';
import '../../../data/repositories/tasks_repository.dart';
import '../../editor/bloc/editor_bloc.dart';
import '../../editor/bloc/task_editor_bloc.dart';
import '../../garden/bloc/garden_bloc.dart';
import '../../garden/garden_actions.dart';
import '../../settings/cubit/settings_cubit.dart';

/// створення, перегляд і редагування роботи (FR-08, FR-12)
/// аргументи: GardenTask — редагування; DateTime — дата нової роботи;
/// String — id ділянки для нової роботи
/// збереженням керує TaskEditorBloc (ЛР №6)
class TaskFormScreen extends StatelessWidget {
  const TaskFormScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => TaskEditorBloc(context.read<TasksRepository>()),
        child: const _TaskForm(),
      );
}

class _TaskForm extends StatefulWidget {
  const _TaskForm();

  @override
  State<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<_TaskForm> {
  static const _noPlant = ''; // значення «Без рослини» у списку

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();

  GardenTask? _editing;
  TaskType _type = TaskType.watering;
  String? _plotId;
  String _plantId = _noPlant;
  late DateTime _date;
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  RepeatRule _repeat = RepeatRule.none;
  bool _reminder = true;
  int _reminderMinutes = 30;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    // типові значення нагадування беремо з налаштувань (SharedPreferences)
    final settings = context.read<SettingsCubit>().state;
    _reminder = settings.notificationsEnabled;
    _reminderMinutes = settings.defaultReminderMinutes;
    _date = DateTime.now();

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is GardenTask) {
      _editing = args;
      _titleController.text = args.title;
      _notesController.text = args.notes;
      _type = args.type;
      _plotId = args.plotId;
      _plantId = args.plantId ?? _noPlant;
      _date = args.dateTime;
      _time = TimeOfDay.fromDateTime(args.dateTime);
      _repeat = args.repeat;
      _reminder = args.reminderMinutes != null;
      _reminderMinutes = args.reminderMinutes ?? _reminderMinutes;
    } else if (args is DateTime) {
      _date = args;
    } else if (args is String) {
      _plotId = args;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(_date.year - 2),
      lastDate: DateTime(_date.year + 3),
      helpText: 'Дата роботи',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  void _onSave() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final dateTime =
        DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
    final editor = context.read<TaskEditorBloc>();
    if (editor.state.isSaving) return;
    final task = GardenTask(
      id: _editing?.id ?? '', // для нової роботи id видасть Firestore
      title: _titleController.text.trim(),
      type: _type,
      plotId: _plotId!,
      plantId: _plantId == _noPlant ? null : _plantId,
      dateTime: dateTime,
      repeat: _repeat,
      reminderMinutes: _reminder ? _reminderMinutes : null,
      isDone: _editing?.isDone ?? false,
      doneAt: _editing?.doneAt,
      notes: _notesController.text.trim(),
    );
    // подія для TaskEditorBloc: створення або оновлення в Firestore
    editor.add(_editing == null
        ? EditorCreateRequested<GardenTask>(task)
        : EditorUpdateRequested<GardenTask>(task));
  }

  /// реакція на результат збереження
  void _onEditorState(BuildContext context, EditorState<GardenTask> state) {
    switch (state) {
      case EditorCreateSuccess<GardenTask>():
        showAppSnackBar(context, 'Роботу заплановано');
        Navigator.of(context).pop();
      case EditorUpdateSuccess<GardenTask>():
        showAppSnackBar(context, 'Зміни збережено');
        Navigator.of(context).pop();
      case EditorFailure<GardenTask>(:final message):
        showAppSnackBar(context, message);
      default:
        break;
    }
  }

  Future<void> _onDelete() async {
    final deleted = await GardenActions.deleteTask(context, _editing!);
    if (deleted && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final garden = context.watch<GardenBloc>().state;
    final plots = garden.plots;
    // рослини лише вибраної ділянки
    final plants = _plotId == null ? const <Plant>[] : garden.plantsOf(_plotId!);
    final isEditing = _editing != null;
    final isSaving =
        context.select((TaskEditorBloc bloc) => bloc.state.isSaving);

    return BlocListener<TaskEditorBloc, EditorState<GardenTask>>(
      listener: _onEditorState,
      child: Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Редагування роботи' : 'Нова робота'),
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
              AppTextField(
                label: 'Назва роботи',
                controller: _titleController,
                hintText: 'Наприклад, Полив томатів',
                textInputAction: TextInputAction.next,
                validator: Validators.title,
              ),
              const SizedBox(height: AppSpacing.large),
              const Text('Тип роботи',
                  style: TextStyle(
                      color: AppColors.labelGreen, fontWeight: FontWeight.w600)),
              const SizedBox(height: AppSpacing.small),
              Wrap(
                spacing: AppSpacing.small,
                runSpacing: AppSpacing.small,
                children: [
                  for (final type in TaskType.values)
                    ChoiceChip(
                      label: Text(type.label),
                      selected: _type == type,
                      onSelected: (_) => setState(() => _type = type),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.large),
              AppDropdownField<String>(
                label: 'Ділянка',
                hintText: 'Оберіть ділянку',
                value: plots.any((p) => p.id == _plotId) ? _plotId : null,
                items: [for (final p in plots) p.id],
                itemLabel: (id) => garden.plotName(id),
                onChanged: (value) => setState(() {
                  _plotId = value;
                  _plantId = _noPlant; // рослина іншої ділянки вже не підходить
                }),
                validator: Validators.selected('Оберіть ділянку'),
              ),
              const SizedBox(height: AppSpacing.large),
              AppDropdownField<String>(
                label: 'Рослина (необовʼязково)',
                value: plants.any((p) => p.id == _plantId) ? _plantId : _noPlant,
                items: [_noPlant, for (final p in plants) p.id],
                itemLabel: (id) =>
                    id == _noPlant ? 'Без рослини' : garden.plantById(id)!.name,
                onChanged: (value) =>
                    setState(() => _plantId = value ?? _noPlant),
              ),
              const SizedBox(height: AppSpacing.large),
              Row(
                children: [
                  Expanded(
                    child: AppPickerField(
                      label: 'Дата',
                      valueText: UkFormat.numericDate(_date),
                      icon: Icons.calendar_today_outlined,
                      onTap: _pickDate,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.normal),
                  SizedBox(
                    width: 130,
                    child: AppPickerField(
                      label: 'Час',
                      valueText: UkFormat.hm(_time.hour, _time.minute),
                      icon: Icons.schedule,
                      onTap: _pickTime,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.large),
              AppDropdownField<RepeatRule>(
                label: 'Повторення',
                value: _repeat,
                items: RepeatRule.values,
                itemLabel: (r) => r.label,
                onChanged: (value) => setState(() => _repeat = value ?? _repeat),
              ),
              const SizedBox(height: AppSpacing.large),
              // нагадування (FR-12), як на макеті: дзвіночок, текст і перемикач;
              // натискання на текст відкриває вибір часу нагадування
              _ReminderCard(
                enabled: _reminder,
                minutes: _reminderMinutes,
                onEnabledChanged: (value) => setState(() => _reminder = value),
                onMinutesChanged: (value) =>
                    setState(() => _reminderMinutes = value),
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
                  child: const Text('Видалити роботу'),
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

/// картка нагадування з перемикачем
class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.enabled,
    required this.minutes,
    required this.onEnabledChanged,
    required this.onMinutesChanged,
  });

  final bool enabled;
  final int minutes;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<int> onMinutesChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.normal, AppSpacing.xs, AppSpacing.small, AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          const Icon(Icons.notifications_none, color: AppColors.primaryDark),
          const SizedBox(width: AppSpacing.normal),
          Expanded(
            child: PopupMenuButton<int>(
              tooltip: 'Коли нагадати',
              enabled: enabled,
              initialValue: minutes,
              onSelected: onMinutesChanged,
              itemBuilder: (_) => [
                for (final m in reminderOptions)
                  PopupMenuItem(value: m, child: Text(reminderLabel(m))),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Нагадування', style: TextStyle(fontSize: 15)),
                    Text(
                      enabled
                          ? '${reminderLabel(minutes)} до початку'
                          : 'Вимкнено',
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Switch(value: enabled, onChanged: onEnabledChanged),
        ],
      ),
    );
  }
}
