import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// шляхи до колекцій поточного користувача:
/// users/{uid}                — профіль
/// users/{uid}/plots/{id}     — ділянки
/// users/{uid}/plants/{id}    — рослини
/// users/{uid}/tasks/{id}     — роботи
class FirestorePaths {
  FirestorePaths({FirebaseFirestore? db, FirebaseAuth? auth})
      : db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore db;
  final FirebaseAuth _auth;

  /// uid поточного користувача (дані доступні лише після входу)
  String get uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Користувач не увійшов');
    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> get userDoc =>
      db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> get plots =>
      userDoc.collection('plots');

  CollectionReference<Map<String, dynamic>> get plants =>
      userDoc.collection('plants');

  CollectionReference<Map<String, dynamic>> get tasks =>
      userDoc.collection('tasks');
}
