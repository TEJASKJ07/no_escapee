import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/alert_settings.dart';
import '../models/deadline.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _deadlinesCol(String uid) {
    return _db.collection('users').doc(uid).collection('deadlines');
  }

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) {
    return _db.collection('users').doc(uid);
  }

  Stream<List<Deadline>> watchDeadlines(String uid) {
    return _deadlinesCol(uid).snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snap) {
        return snap.docs.map(Deadline.fromFirestore).toList();
      },
    );
  }

  Future<void> upsertDeadline(String uid, Deadline deadline) {
    return _deadlinesCol(uid)
        .doc(deadline.id)
        .set(deadline.toFirestore(), SetOptions(merge: true));
  }

  Future<void> setDone(String uid, String deadlineId, bool isDone) {
    return _deadlinesCol(uid).doc(deadlineId).update(<String, dynamic>{
      'isDone': isDone,
    });
  }

  Future<void> deleteDeadline(String uid, String deadlineId) {
    return _deadlinesCol(uid).doc(deadlineId).delete();
  }

  Stream<AlertSettings> watchSettings(String uid) {
    return _userDoc(uid).snapshots().map(
      (DocumentSnapshot<Map<String, dynamic>> doc) {
        return AlertSettings.fromMap(doc.data());
      },
    );
  }

  Future<void> saveSettings(String uid, AlertSettings settings) {
    return _userDoc(uid).set(settings.toMap(), SetOptions(merge: true));
  }

  Future<void> saveFcmToken(String uid, String token) {
    return _userDoc(uid).set(
      <String, dynamic>{'fcmToken': token},
      SetOptions(merge: true),
    );
  }
}