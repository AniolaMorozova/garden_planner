import '../models/plant.dart';

/// робота з колекцією рослин користувача (FR-07)
abstract interface class PlantsRepository {
  Future<List<Plant>> getPlants();
  Stream<List<Plant>> watchPlants();
  Future<Plant> addPlant(Plant plant);
  Future<void> updatePlant(Plant plant);

  /// видаляє рослину; у роботах прибирається посилання на неї
  Future<void> deletePlant(String id);
}
