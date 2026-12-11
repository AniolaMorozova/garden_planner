import '../models/plot.dart';

/// робота з колекцією ділянок користувача (FR-06)
abstract interface class PlotsRepository {
  /// одноразове читання всіх ділянок
  Future<List<Plot>> getPlots();

  /// потік змін колекції в реальному часі (синхронізація між пристроями)
  Stream<List<Plot>> watchPlots();

  /// створює ділянку, id генерує сховище; повертає ділянку з id
  Future<Plot> addPlot(Plot plot);

  /// оновлює наявну ділянку
  Future<void> updatePlot(Plot plot);

  /// видаляє ділянку разом з її рослинами й роботами
  Future<void> deletePlot(String id);
}
