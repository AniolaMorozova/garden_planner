import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/garden_task.dart';
import '../../../data/models/plant.dart';
import '../../../data/models/plot.dart';
import '../../../data/repositories/garden_repository.dart';

// ======================= ПОДІЇ =======================

sealed class GardenEvent {}

/// завантажити всі дані і підписатися на зміни в хмарі (ЛР №6)
final class GardenLoadRequested extends GardenEvent {}

/// внутрішні події: нова версія колекції прийшла з Firestore
final class _PlotsSynced extends GardenEvent {
  _PlotsSynced(this.plots);
  final List<Plot> plots;
}

final class _PlantsSynced extends GardenEvent {
  _PlantsSynced(this.plants);
  final List<Plant> plants;
}

final class _TasksSynced extends GardenEvent {
  _TasksSynced(this.tasks);
  final List<GardenTask> tasks;
}

final class _SyncFailed extends GardenEvent {}

/// створити або оновити ділянку (вимога 3.4)
final class PlotSaved extends GardenEvent {
  PlotSaved(this.plot);
  final Plot plot;
}

/// видалити ділянку разом з її рослинами й роботами
final class PlotDeleted extends GardenEvent {
  PlotDeleted(this.plotId);
  final String plotId;
}

final class PlantSaved extends GardenEvent {
  PlantSaved(this.plant);
  final Plant plant;
}

final class PlantDeleted extends GardenEvent {
  PlantDeleted(this.plantId);
  final String plantId;
}

final class TaskSaved extends GardenEvent {
  TaskSaved(this.task);
  final GardenTask task;
}

final class TaskDeleted extends GardenEvent {
  TaskDeleted(this.taskId);
  final String taskId;
}

/// відмітити роботу виконаною / зняти відмітку (FR-09)
final class TaskToggled extends GardenEvent {
  TaskToggled(this.taskId, this.isDone);
  final String taskId;
  final bool isDone;
}

// ======================= СТАН =======================

enum GardenStatus { initial, loading, ready, failure }

/// усі дані саду + статус завантаження
class GardenState {
  const GardenState({
    this.status = GardenStatus.initial,
    this.plots = const [],
    this.plants = const [],
    this.tasks = const [],
    this.errorMessage,
  });

  final GardenStatus status;
  final List<Plot> plots;
  final List<Plant> plants;
  final List<GardenTask> tasks;

  /// повідомлення про помилку (показується в snackbar)
  final String? errorMessage;

  GardenState copyWith({
    GardenStatus? status,
    List<Plot>? plots,
    List<Plant>? plants,
    List<GardenTask>? tasks,
    String? errorMessage,
  }) =>
      GardenState(
        status: status ?? this.status,
        plots: plots ?? this.plots,
        plants: plants ?? this.plants,
        tasks: tasks ?? this.tasks,
        errorMessage: errorMessage, // помилка показується лише один раз
      );

  // ---- зручні методи для екранів ----

  Plot? plotById(String id) => _firstOrNull(plots, (p) => p.id == id);

  Plant? plantById(String? id) =>
      id == null ? null : _firstOrNull(plants, (p) => p.id == id);

  GardenTask? taskById(String id) => _firstOrNull(tasks, (t) => t.id == id);

  String plotName(String id) => plotById(id)?.name ?? 'Без ділянки';

  List<Plant> plantsOf(String plotId) =>
      plants.where((p) => p.plotId == plotId).toList();

  /// роботи ділянки, від найближчих
  List<GardenTask> tasksOfPlot(String plotId) =>
      _sorted(tasks.where((t) => t.plotId == plotId));

  /// роботи на конкретний день, відсортовані за часом
  /// (повторювані роботи теж потрапляють на кожну свою дату)
  List<GardenTask> tasksOn(DateTime day) => tasks.where((t) => t.isOn(day)).toList()
    ..sort((a, b) => (a.dateTime.hour * 60 + a.dateTime.minute)
        .compareTo(b.dateTime.hour * 60 + b.dateTime.minute));

  static List<GardenTask> _sorted(Iterable<GardenTask> items) =>
      items.toList()..sort((a, b) => a.dateTime.compareTo(b.dateTime));

  static T? _firstOrNull<T>(List<T> list, bool Function(T) test) {
    for (final item in list) {
      if (test(item)) return item;
    }
    return null;
  }
}

// ======================= BLoC =======================

/// керує ділянками, рослинами та роботами (вимоги 3.3 і 3.4)
/// зміни показуються одразу (оптимістично), а якщо репозиторій
/// поверне помилку — повертаємо попередній стан і показуємо повідомлення
class GardenBloc extends Bloc<GardenEvent, GardenState> {
  GardenBloc(this._repository) : super(const GardenState()) {
    on<GardenLoadRequested>(_onLoad);
    on<_PlotsSynced>((event, emit) => _synced(emit, 'plots', plots: event.plots));
    on<_PlantsSynced>((event, emit) => _synced(emit, 'plants', plants: event.plants));
    on<_TasksSynced>((event, emit) => _synced(emit, 'tasks', tasks: event.tasks));
    on<_SyncFailed>((event, emit) => emit(state.copyWith(
          status: state.status == GardenStatus.ready
              ? GardenStatus.ready // дані вже є — лишаємо їх
              : GardenStatus.failure,
          errorMessage: 'Не вдалося завантажити дані',
        )));
    on<PlotSaved>((event, emit) => _change(
          emit,
          state.copyWith(plots: _upsert(state.plots, event.plot, (p) => p.id == event.plot.id)),
          () => _repository.savePlot(event.plot),
        ));
    on<PlotDeleted>((event, emit) => _change(
          emit,
          state.copyWith(
            plots: state.plots.where((p) => p.id != event.plotId).toList(),
            plants: state.plants.where((p) => p.plotId != event.plotId).toList(),
            tasks: state.tasks.where((t) => t.plotId != event.plotId).toList(),
          ),
          () => _repository.deletePlot(event.plotId),
        ));
    on<PlantSaved>((event, emit) => _change(
          emit,
          state.copyWith(plants: _upsert(state.plants, event.plant, (p) => p.id == event.plant.id)),
          () => _repository.savePlant(event.plant),
        ));
    on<PlantDeleted>((event, emit) => _change(
          emit,
          state.copyWith(
            plants: state.plants.where((p) => p.id != event.plantId).toList(),
            tasks: [
              for (final t in state.tasks)
                t.plantId == event.plantId ? t.copyWith(clearPlant: true) : t,
            ],
          ),
          () => _repository.deletePlant(event.plantId),
        ));
    on<TaskSaved>((event, emit) => _change(
          emit,
          state.copyWith(tasks: _upsert(state.tasks, event.task, (t) => t.id == event.task.id)),
          () => _repository.saveTask(event.task),
        ));
    on<TaskDeleted>((event, emit) => _change(
          emit,
          state.copyWith(tasks: state.tasks.where((t) => t.id != event.taskId).toList()),
          () => _repository.deleteTask(event.taskId),
        ));
    on<TaskToggled>((event, emit) async {
      final task = state.taskById(event.taskId);
      if (task == null) return;
      final updated = task.copyWith(isDone: event.isDone);
      await _change(
        emit,
        state.copyWith(tasks: _upsert(state.tasks, updated, (t) => t.id == task.id)),
        () => _repository.saveTask(updated),
      );
    });
  }

  final GardenRepository _repository;

  /// активні підписки на колекції Firestore
  final List<StreamSubscription<Object?>> _subscriptions = [];

  /// які колекції вже прийшли після підписки
  final Set<String> _received = {};

  /// підписка на три колекції: Firestore спочатку віддає дані з кешу,
  /// а потім надсилає кожну зміну (з цього чи іншого пристрою)
  Future<void> _onLoad(GardenLoadRequested event, Emitter<GardenState> emit) async {
    emit(state.copyWith(status: GardenStatus.loading));
    await _cancelSubscriptions();
    _received.clear();
    void onError(Object _) => add(_SyncFailed());
    _subscriptions.addAll([
      _repository.watchPlots().listen((v) => add(_PlotsSynced(v)), onError: onError),
      _repository.watchPlants().listen((v) => add(_PlantsSynced(v)), onError: onError),
      _repository.watchTasks().listen((v) => add(_TasksSynced(v)), onError: onError),
    ]);
  }

  /// оновлює одну колекцію; стан ready — коли прийшли всі три
  void _synced(
    Emitter<GardenState> emit,
    String collection, {
    List<Plot>? plots,
    List<Plant>? plants,
    List<GardenTask>? tasks,
  }) {
    _received.add(collection);
    final allReceived = _received.length == 3;
    // поки не прийшли всі колекції, лишаємось у стані loading
    if (!allReceived) {
      emit(GardenState(
        status: GardenStatus.loading,
        plots: plots ?? state.plots,
        plants: plants ?? state.plants,
        tasks: tasks ?? state.tasks,
      ));
      return;
    }
    emit(state.copyWith(
      status: GardenStatus.ready,
      plots: plots,
      plants: plants,
      tasks: tasks,
    ));
  }

  Future<void> _cancelSubscriptions() async {
    for (final s in _subscriptions) {
      await s.cancel();
    }
    _subscriptions.clear();
  }

  @override
  Future<void> close() async {
    await _cancelSubscriptions();
    return super.close();
  }

  /// оптимістична зміна: одразу показуємо новий стан, потім зберігаємо
  Future<void> _change(
    Emitter<GardenState> emit,
    GardenState newState,
    Future<void> Function() save,
  ) async {
    final previous = state;
    emit(newState);
    try {
      await save();
    } catch (_) {
      emit(previous.copyWith(errorMessage: 'Не вдалося зберегти зміни'));
    }
  }

  /// замінює елемент з тим самим id або додає новий
  static List<T> _upsert<T>(List<T> list, T item, bool Function(T) sameId) {
    final index = list.indexWhere(sameId);
    final copy = List<T>.of(list);
    if (index == -1) {
      copy.add(item);
    } else {
      copy[index] = item;
    }
    return copy;
  }
}
