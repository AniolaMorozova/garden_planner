import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/plot.dart';
import '../plots_repository.dart';
import 'firestore_paths.dart';

/// ділянки в Cloud Firestore: users/{uid}/plots
class FirestorePlotsRepository implements PlotsRepository {
  FirestorePlotsRepository(this._paths);

  final FirestorePaths _paths;

  /// колекція з конвертером: Firestore одразу повертає обʼєкти Plot
  CollectionReference<Plot> get _plots => _paths.plots.withConverter<Plot>(
        fromFirestore: (snap, _) => Plot.fromFirestore(snap.id, snap.data()!),
        toFirestore: (plot, _) => plot.toFirestore(),
      );

  @override
  Future<List<Plot>> getPlots() async {
    final snapshot = await _plots.orderBy('name').get();
    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  @override
  Stream<List<Plot>> watchPlots() => _plots
      .orderBy('name')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  @override
  Future<Plot> addPlot(Plot plot) async {
    final ref = _plots.doc(); // новий документ з автоматичним id
    final created = Plot(
      id: ref.id,
      name: plot.name,
      area: plot.area,
      type: plot.type,
      lighting: plot.lighting,
      notes: plot.notes,
      photoUrl: plot.photoUrl,
    );
    await ref.set(created);
    return created;
  }

  @override
  Future<void> updatePlot(Plot plot) =>
      // merge — оновлюються лише передані поля, документ створюється, якщо його нема
      _plots.doc(plot.id).set(plot, SetOptions(merge: true));

  @override
  Future<void> deletePlot(String id) async {
    // пакетний запис: ділянка, її рослини та роботи видаляються атомарно
    final batch = _paths.db.batch();
    final plants = await _paths.plants.where('plotId', isEqualTo: id).get();
    final tasks = await _paths.tasks.where('plotId', isEqualTo: id).get();
    for (final doc in [...plants.docs, ...tasks.docs]) {
      batch.delete(doc.reference);
    }
    batch.delete(_paths.plots.doc(id));
    await batch.commit();
  }
}
