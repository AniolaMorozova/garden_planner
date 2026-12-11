import '../models/garden_task.dart';

/// робота з колекцією запланованих робіт користувача (FR-08, FR-09)
abstract interface class TasksRepository {
  Future<List<GardenTask>> getTasks();
  Stream<List<GardenTask>> watchTasks();
  Future<GardenTask> addTask(GardenTask task);
  Future<void> updateTask(GardenTask task);
  Future<void> deleteTask(String id);
}
