import '../../../data/models/garden_task.dart';
import '../../../data/repositories/tasks_repository.dart';
import 'editor_bloc.dart';

/// планування та редагування садової роботи (FR-08) через TasksRepository
class TaskEditorBloc extends EditorBloc<GardenTask> {
  TaskEditorBloc(this._repository);

  final TasksRepository _repository;

  @override
  Future<GardenTask> create(GardenTask item) => _repository.addTask(item);

  @override
  Future<void> update(GardenTask item) => _repository.updateTask(item);
}
