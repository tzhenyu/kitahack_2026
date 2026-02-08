import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_config.dart';
import '../models/child_profile.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<AppConfig?> getAppConfig(String uid) async {
    final doc = await _db
        .collection('users')
        .doc(uid)
        .collection('settings')
        .doc('app_config')
        .get();
    if (!doc.exists) return null;
    return AppConfig.fromMap(doc.data());
  }

  Future<void> setAppConfig(String uid, AppConfig config) async {
    final ref = _db
        .collection('users')
        .doc(uid)
        .collection('settings')
        .doc('app_config');
    final Map<String, dynamic> data = {};
    if (config.lastMode != null) data['last_mode'] = config.lastMode;
    if (config.isNewUser != null) data['is_new_user'] = config.isNewUser;
    if (config.accountCreatedAt != null) {
      data['account_created_at'] = Timestamp.fromDate(config.accountCreatedAt!);
    } else {
      // if not provided, set server timestamp (useful for initial creation)
      data['account_created_at'] = FieldValue.serverTimestamp();
    }
    await ref.set(data, SetOptions(merge: true));
  }

  Future<String> createChildProfile(
    String parentUid,
    ChildProfile profile, {
    int initialBuffer = 3,
  }) async {
    final childrenRef = _db
        .collection('users')
        .doc(parentUid)
        .collection('children');
    final docRef = childrenRef.doc();
    final toSave = profile.toMap()..addAll({'is_active': true});
    // ensure created_at is set server-side
    await docRef.set({...toSave, 'created_at': FieldValue.serverTimestamp()});
    await generateInitialBuffer(parentUid, docRef.id, count: initialBuffer);
    return docRef.id;
  }

  Future<void> generateInitialBuffer(
    String parentUid,
    String childId, {
    int count = 3,
  }) async {
    final bufferRef = _db
        .collection('users')
        .doc(parentUid)
        .collection('children')
        .doc(childId)
        .collection('buffer_sessions');

    final batch = _db.batch();
    for (var i = 0; i < count; i++) {
      final doc = bufferRef.doc();
      batch.set(doc, {
        'title': 'Welcome Session ${i + 1}',
        'content': 'This is an auto-generated starter session.',
        'ready': true,
        'created_at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> saveSessionLog(
    String parentUid,
    String childId,
    Map<String, dynamic> payload,
  ) async {
    final logsRef = _db
        .collection('users')
        .doc(parentUid)
        .collection('children')
        .doc(childId)
        .collection('session_logs');
    await logsRef.add({...payload, 'created_at': FieldValue.serverTimestamp()});
  }

  Future<List<ChildProfile>> listChildren(String parentUid) async {
    final childrenRef = _db
        .collection('users')
        .doc(parentUid)
        .collection('children');
    final snap = await childrenRef.get();
    return snap.docs.map((d) => ChildProfile.fromMap(d.data(), d.id)).toList();
  }

  Future<List<Map<String, dynamic>>> fetchBufferSessions(
    String parentUid,
    String childId, {
    int limit = 20,
  }) async {
    final bufferRef = _db
        .collection('users')
        .doc(parentUid)
        .collection('children')
        .doc(childId)
        .collection('buffer_sessions');
    final snap = await bufferRef
        .orderBy('created_at', descending: false)
        .limit(limit)
        .get();
    return snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
  }
}
