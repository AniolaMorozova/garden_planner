import '../models/app_user.dart';
import '../models/garden_task.dart';
import '../models/plant.dart';
import '../models/plot.dart';
import 'plants_repository.dart';
import 'plots_repository.dart';
import 'tasks_repository.dart';

/// спільний доступ до всіх даних саду: ділянки, рослини, роботи
/// реалізації: FirestoreGardenRepository (Cloud Firestore) і
/// MockGardenRepository (дані в памʼяті, для тестів)
/// методи fetch*/save* лишились з ЛР №5, щоб GardenBloc працював без змін
abstract class GardenRepository
    implements PlotsRepository, PlantsRepository, TasksRepository {
  Future<List<Plot>> fetchPlots() => getPlots();
  Future<List<Plant>> fetchPlants() => getPlants();
  Future<List<GardenTask>> fetchTasks() => getTasks();

  /// збереження без різниці «нове чи наявне» (update працює як upsert)
  Future<Plot> savePlot(Plot plot) async {
    await updatePlot(plot);
    return plot;
  }

  Future<Plant> savePlant(Plant plant) async {
    await updatePlant(plant);
    return plant;
  }

  Future<GardenTask> saveTask(GardenTask task) async {
    await updateTask(task);
    return task;
  }

  /// зберігає профіль користувача в базі (документ users/{uid})
  Future<void> syncUserProfile(AppUser user) async {}
}
