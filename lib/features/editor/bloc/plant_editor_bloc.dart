import '../../../data/models/plant.dart';
import '../../../data/repositories/plants_repository.dart';
import 'editor_bloc.dart';

/// створення та редагування рослини (FR-07) через PlantsRepository
class PlantEditorBloc extends EditorBloc<Plant> {
  PlantEditorBloc(this._repository);

  final PlantsRepository _repository;

  @override
  Future<Plant> create(Plant item) => _repository.addPlant(item);

  @override
  Future<void> update(Plant item) => _repository.updatePlant(item);
}
