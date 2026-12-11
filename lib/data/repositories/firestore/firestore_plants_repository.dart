import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/plant.dart';
import '../plants_repository.dart';
import 'firestore_paths.dart';

/// рослини в Cloud Firestore: users/{uid}/plants
class FirestorePlantsRepository implements PlantsRepository {
  FirestorePlantsRepository(this._paths);

  final FirestorePaths _paths;

  CollectionReference<Plant> get _plants => _paths.plants.withConverter<Plant>(
        fromFirestore: (snap, _) => Plant.fromFirestore(snap.id, snap.data()!),
        toFirestore: (plant, _) => plant.toFirestore(),
      );

  @override
  Future<List<Plant>> getPlants() async {
    final snapshot = await _plants.orderBy('name').get();
    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  @override
  Stream<List<Plant>> watchPlants() => _plants
      .orderBy('name')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  @override
  Future<Plant> addPlant(Plant plant) async {
    final ref = _plants.doc();
    final created = Plant(
      id: ref.id,
      plotId: plant.plotId,
      name: plant.name,
      status: plant.status,
      plantedAt: plant.plantedAt,
      notes: plant.notes,
      photoUrl: plant.photoUrl,
    );
    await ref.set(created);
    return created;
  }

  @override
  Future<void> updatePlant(Plant plant) =>
      _plants.doc(plant.id).set(plant, SetOptions(merge: true));

  @override
  Future<void> deletePlant(String id) async {
    // роботи з цією рослиною лишаються, лише прибираємо посилання
    final batch = _paths.db.batch();
    final tasks = await _paths.tasks.where('plantId', isEqualTo: id).get();
    for (final doc in tasks.docs) {
      batch.update(doc.reference, {'plantId': null});
    }
    batch.delete(_paths.plants.doc(id));
    await batch.commit();
  }
}
