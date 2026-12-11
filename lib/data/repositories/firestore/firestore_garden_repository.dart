import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/app_user.dart';
import '../../models/garden_task.dart';
import '../../models/plant.dart';
import '../../models/plot.dart';
import '../garden_repository.dart';
import 'firestore_paths.dart';
import 'firestore_plants_repository.dart';
import 'firestore_plots_repository.dart';
import 'firestore_tasks_repository.dart';

/// усі дані саду в Cloud Firestore: передає виклики репозиторіям колекцій
class FirestoreGardenRepository extends GardenRepository {
  FirestoreGardenRepository({FirestorePaths? paths})
      : this._(paths ?? FirestorePaths());

  FirestoreGardenRepository._(this._paths)
      : _plots = FirestorePlotsRepository(_paths),
        _plants = FirestorePlantsRepository(_paths),
        _tasks = FirestoreTasksRepository(_paths);

  final FirestorePaths _paths;
  final FirestorePlotsRepository _plots;
  final FirestorePlantsRepository _plants;
  final FirestoreTasksRepository _tasks;

  // ---- ділянки ----
  @override
  Future<List<Plot>> getPlots() => _plots.getPlots();
  @override
  Stream<List<Plot>> watchPlots() => _plots.watchPlots();
  @override
  Future<Plot> addPlot(Plot plot) => _plots.addPlot(plot);
  @override
  Future<void> updatePlot(Plot plot) => _plots.updatePlot(plot);
  @override
  Future<void> deletePlot(String id) => _plots.deletePlot(id);

  // ---- рослини ----
  @override
  Future<List<Plant>> getPlants() => _plants.getPlants();
  @override
  Stream<List<Plant>> watchPlants() => _plants.watchPlants();
  @override
  Future<Plant> addPlant(Plant plant) => _plants.addPlant(plant);
  @override
  Future<void> updatePlant(Plant plant) => _plants.updatePlant(plant);
  @override
  Future<void> deletePlant(String id) => _plants.deletePlant(id);

  // ---- роботи ----
  @override
  Future<List<GardenTask>> getTasks() => _tasks.getTasks();
  @override
  Stream<List<GardenTask>> watchTasks() => _tasks.watchTasks();
  @override
  Future<GardenTask> addTask(GardenTask task) => _tasks.addTask(task);
  @override
  Future<void> updateTask(GardenTask task) => _tasks.updateTask(task);
  @override
  Future<void> deleteTask(String id) => _tasks.deleteTask(id);

  /// документ профілю users/{uid}
  @override
  Future<void> syncUserProfile(AppUser user) => _paths.userDoc.set({
        'fullName': user.fullName,
        'email': user.email,
        'photoUrl': user.photoUrl,
        if (user.createdAt != null)
          'createdAt': Timestamp.fromDate(user.createdAt!),
        'lastLoginAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
}
