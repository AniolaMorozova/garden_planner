import 'dart:async';

import '../mock/mock_data.dart';
import '../models/garden_task.dart';
import '../models/plant.dart';
import '../models/plot.dart';
import 'garden_repository.dart';

/// тестова реалізація: дані з MockData лежать у памʼяті,
/// а затримка імітує запит до сервера (щоб було видно стан завантаження)
class MockGardenRepository extends GardenRepository {
  MockGardenRepository({this.delay = const Duration(milliseconds: 600)});

  final Duration delay;

  // копії списків, бо MockData змінювати не можна
  final List<Plot> _plots = List.of(MockData.plots);
  final List<Plant> _plants = List.of(MockData.plants);
  final List<GardenTask> _tasks = List.of(MockData.tasks);

  /// сповіщає підписників watch* про будь-яку зміну
  final _changes = StreamController<void>.broadcast();
  int _counter = 0;

  String _newId(String prefix) => '${prefix}_mock_${++_counter}';

  Future<void> _wait() => Future.delayed(delay);

  void _notify() => _changes.add(null);

  /// поточний список + нові версії після кожної зміни
  Stream<List<T>> _watch<T>(List<T> Function() current) async* {
    await _wait();
    yield List.unmodifiable(current());
    yield* _changes.stream.map((_) => List<T>.unmodifiable(current()));
  }

  // ---------------- ділянки ----------------

  @override
  Future<List<Plot>> getPlots() async {
    await _wait();
    return List.unmodifiable(_plots);
  }

  @override
  Stream<List<Plot>> watchPlots() => _watch(() => _plots);

  @override
  Future<Plot> addPlot(Plot plot) async {
    final created = Plot(
      id: _newId('plot'),
      name: plot.name,
      area: plot.area,
      type: plot.type,
      lighting: plot.lighting,
      notes: plot.notes,
      photoUrl: plot.photoUrl,
    );
    await updatePlot(created);
    return created;
  }

  @override
  Future<void> updatePlot(Plot plot) async {
    await _wait();
    _upsert(_plots, plot, (p) => p.id == plot.id);
    _notify();
  }

  @override
  Future<void> deletePlot(String id) async {
    await _wait();
    _plots.removeWhere((p) => p.id == id);
    // разом з ділянкою видаляються її рослини і роботи
    _plants.removeWhere((p) => p.plotId == id);
    _tasks.removeWhere((t) => t.plotId == id);
    _notify();
  }

  // ---------------- рослини ----------------

  @override
  Future<List<Plant>> getPlants() async {
    await _wait();
    return List.unmodifiable(_plants);
  }

  @override
  Stream<List<Plant>> watchPlants() => _watch(() => _plants);

  @override
  Future<Plant> addPlant(Plant plant) async {
    final created = Plant(
      id: _newId('plant'),
      plotId: plant.plotId,
      name: plant.name,
      status: plant.status,
      plantedAt: plant.plantedAt,
      notes: plant.notes,
      photoUrl: plant.photoUrl,
    );
    await updatePlant(created);
    return created;
  }

  @override
  Future<void> updatePlant(Plant plant) async {
    await _wait();
    _upsert(_plants, plant, (p) => p.id == plant.id);
    _notify();
  }

  @override
  Future<void> deletePlant(String id) async {
    await _wait();
    _plants.removeWhere((p) => p.id == id);
    // у роботах цієї рослини просто прибираємо посилання на неї
    for (var i = 0; i < _tasks.length; i++) {
      if (_tasks[i].plantId == id) {
        _tasks[i] = _tasks[i].copyWith(clearPlant: true);
      }
    }
    _notify();
  }

  // ---------------- роботи ----------------

  @override
  Future<List<GardenTask>> getTasks() async {
    await _wait();
    return List.unmodifiable(_tasks);
  }

  @override
  Stream<List<GardenTask>> watchTasks() => _watch(() => _tasks);

  @override
  Future<GardenTask> addTask(GardenTask task) async {
    final created = GardenTask(
      id: _newId('task'),
      title: task.title,
      type: task.type,
      plotId: task.plotId,
      plantId: task.plantId,
      dateTime: task.dateTime,
      repeat: task.repeat,
      reminderMinutes: task.reminderMinutes,
      isDone: task.isDone,
      doneAt: task.doneAt,
      notes: task.notes,
    );
    await updateTask(created);
    return created;
  }

  @override
  Future<void> updateTask(GardenTask task) async {
    await _wait();
    _upsert(_tasks, task, (t) => t.id == task.id);
    _notify();
  }

  @override
  Future<void> deleteTask(String id) async {
    await _wait();
    _tasks.removeWhere((t) => t.id == id);
    _notify();
  }

  /// замінює елемент, якщо він уже є, інакше додає новий
  void _upsert<T>(List<T> list, T item, bool Function(T) sameId) {
    final index = list.indexWhere(sameId);
    if (index == -1) {
      list.add(item);
    } else {
      list[index] = item;
    }
  }
}
