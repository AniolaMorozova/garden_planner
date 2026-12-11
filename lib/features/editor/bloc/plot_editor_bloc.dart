import '../../../data/models/plot.dart';
import '../../../data/repositories/plots_repository.dart';
import 'editor_bloc.dart';

/// створення та редагування ділянки (FR-06) через PlotsRepository
class PlotEditorBloc extends EditorBloc<Plot> {
  PlotEditorBloc(this._repository);

  final PlotsRepository _repository;

  @override
  Future<Plot> create(Plot item) => _repository.addPlot(item);

  @override
  Future<void> update(Plot item) => _repository.updatePlot(item);
}
