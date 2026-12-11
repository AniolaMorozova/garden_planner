import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/garden_task.dart';
import '../tasks_repository.dart';
import 'firestore_paths.dart';

/// заплановані роботи в Cloud Firestore: users/{uid}/tasks
class FirestoreTasksRepository implements TasksRepository {
  FirestoreTasksRepository(this._paths);

  final FirestorePaths _paths;

  CollectionReference<GardenTask> get _tasks =>
      _paths.tasks.withConverter<GardenTask>(
        fromFirestore: (snap, _) =>
            GardenTask.fromFirestore(snap.id, snap.data()!),
        toFirestore: (task, _) => task.toFirestore(),
      );

  @override
  Future<List<GardenTask>> getTasks() async {
    final snapshot = await _tasks.orderBy('dateTime').get();
    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  @override
  Stream<List<GardenTask>> watchTasks() => _tasks
      .orderBy('dateTime')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  @override
  Future<GardenTask> addTask(GardenTask task) async {
    final ref = _tasks.doc();
    final created = GardenTask(
      id: ref.id,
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
    await ref.set(created);
    return created;
  }

  @override
  Future<void> updateTask(GardenTask task) =>
      _tasks.doc(task.id).set(task, SetOptions(merge: true));

  @override
  Future<void> deleteTask(String id) => _tasks.doc(id).delete();
}
