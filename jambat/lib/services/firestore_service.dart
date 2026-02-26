import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_config.dart';
import '../models/child_profile.dart';
import '../models/preferences.dart';
import 'logger_service.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<AppConfig?> getAppConfig(String uid) async {
    try {
      Logger.info('Firestore: fetching app_config for $uid');
      final doc = await _db
          .collection('users')
          .doc(uid)
          .collection('settings')
          .doc('app_config')
          .get();
      if (!doc.exists) {
        Logger.info('Firestore: app_config not found');
        return null;
      }
      Logger.success('Firestore: app_config found');
      return AppConfig.fromMap(doc.data());
    } catch (e, stack) {
      Logger.error('Firestore: getAppConfig Error', e, stack);
      rethrow;
    }
  }

  Future<void> setAppConfig(String uid, AppConfig config) async {
    try {
      Logger.info('Firestore: setting app_config for $uid');
      final ref = _db
          .collection('users')
          .doc(uid)
          .collection('settings')
          .doc('app_config');
      final Map<String, dynamic> data = {};
      if (config.lastMode != null) data['last_mode'] = config.lastMode;
      if (config.isNewUser != null) data['is_new_user'] = config.isNewUser;
      if (config.parentPin != null) data['parent_pin'] = config.parentPin;
      if (config.accountCreatedAt != null) {
        data['account_created_at'] = Timestamp.fromDate(
          config.accountCreatedAt!,
        );
      } else {
        // if not provided, set server timestamp (useful for initial creation)
        data['account_created_at'] = FieldValue.serverTimestamp();
      }
      await ref.set(data, SetOptions(merge: true));
      Logger.success('Firestore: app_config saved');
    } catch (e, stack) {
      Logger.error('Firestore: setAppConfig Error', e, stack);
      rethrow;
    }
  }

  Future<String> createChildProfile(
    String parentUid,
    ChildProfile profile,
  ) async {
    final childrenRef = _db
        .collection('users')
        .doc(parentUid)
        .collection('children');
    final docRef = childrenRef.doc();
    final toSave = profile.toMap()..addAll({'is_active': true});
    // ensure created_at is set server-side
    await docRef.set({...toSave, 'created_at': FieldValue.serverTimestamp()});
    return docRef.id;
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

  /// Updates preference fields on an existing child document without
  /// overwriting unchanged fields.
  Future<void> updateChildPreferences(
    String parentUid,
    String childId,
    Map<String, dynamic> prefs,
  ) async {
    await _db
        .collection('users')
        .doc(parentUid)
        .collection('children')
        .doc(childId)
        .update(prefs);
  }

  Future<List<ChildProfile>> listChildren(String parentUid) async {
    final childrenRef = _db
        .collection('users')
        .doc(parentUid)
        .collection('children');
    final snap = await childrenRef.get();
    return snap.docs.map((d) => ChildProfile.fromMap(d.data(), d.id)).toList();
  }

  Future<ChildProfile?> getChildProfile(
    String parentUid,
    String childId,
  ) async {
    final childDoc = await _db
        .collection('users')
        .doc(parentUid)
        .collection('children')
        .doc(childId)
        .get();

    if (!childDoc.exists) {
      return null;
    }

    return ChildProfile.fromMap(childDoc.data() ?? {}, childDoc.id);
  }

  /// Loads a child document and parses it as [GamePreferences], including
  /// all preference fields saved by the chatbot (themes, difficulty, etc.).
  Future<GamePreferences?> getChildPreferences(
    String parentUid,
    String childId,
  ) async {
    final childDoc = await _db
        .collection('users')
        .doc(parentUid)
        .collection('children')
        .doc(childId)
        .get();

    if (!childDoc.exists) return null;
    return GamePreferences.fromMap(childDoc.data() ?? {}, childDoc.id);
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

  /// Fetch active (incomplete) stories for a child
  Future<List<Map<String, dynamic>>> fetchActiveSessions(
    String parentUid,
    String childId, {
    int limit = 20,
  }) async {
    try {
      Logger.info('Fetching active sessions for child: $childId');
      final bufferRef = _db
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('buffer_sessions');
      final snap = await bufferRef
          .where('ready', isEqualTo: true)
          .where('completed', isNotEqualTo: true)
          .orderBy('completed')
          .orderBy('created_at', descending: true)
          .limit(limit)
          .get();
      return snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (e) {
      Logger.error('Failed to fetch active sessions: $e');
      return [];
    }
  }

  /// Fetch completed stories for a child
  Future<List<Map<String, dynamic>>> fetchCompletedSessions(
    String parentUid,
    String childId, {
    int limit = 20,
  }) async {
    try {
      Logger.info('Fetching completed sessions for child: $childId');
      final bufferRef = _db
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('buffer_sessions');
      final snap = await bufferRef
          .where('completed', isEqualTo: true)
          .orderBy('completed_at', descending: true)
          .limit(limit)
          .get();
      return snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (e) {
      Logger.error('Failed to fetch completed sessions: $e');
      return [];
    }
  }

  /// Mark a story as completed in Firestore
  Future<bool> markStoryAsCompleted(
    String parentUid,
    String childId,
    String storyId,
  ) async {
    try {
      Logger.info('Marking story as completed: $storyId');
      await _db
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('buffer_sessions')
          .doc(storyId)
          .update({
            'completed': true,
            'completed_at': FieldValue.serverTimestamp(),
          });
      Logger.success('Story marked as completed: $storyId');
      return true;
    } catch (e) {
      Logger.error('Failed to mark story as completed: $e');
      return false;
    }
  }
}
