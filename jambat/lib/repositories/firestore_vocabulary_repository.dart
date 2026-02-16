import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/vocabulary_word.dart';
import '../services/logger_service.dart';
import 'vocabulary_repository.dart';

class FirestoreVocabularyRepository implements VocabularyRepository {
  final FirebaseFirestore _firestore;

  FirestoreVocabularyRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<VocabularyWord>?> fetchVocabularyForStory(String storyId) async {
    try {
      Logger.info('Fetching vocabulary for story: $storyId');

      // Stories can be in buffer_sessions or completed_sessions
      // We'll try to find it in the story's outline field
      // This is simplified - in production you may need to search both collections

      Logger.warning(
        'fetchVocabularyForStory not fully implemented - returns empty list',
      );
      return [];
    } catch (e) {
      Logger.error('Failed to fetch vocabulary for story: $e');
      return null;
    }
  }

  @override
  Future<void> saveVocabSessionLog({
    required String childId,
    required String sessionId,
    required String storyId,
    required int sessionDifficultyStartLevel,
    required int sessionDifficultyEndLevel,
    required int totalWords,
    required int correctWords,
    required int failedWords,
    required double accuracyPercentage,
    required int totalDurationSeconds,
    required List<Map<String, dynamic>> wordsDetail,
  }) async {
    try {
      Logger.info('Saving vocabulary game log for child: $childId');

      // Get parent UID from child document
      final childDoc = await _firestore
          .collection('users')
          .doc(childId.split('_')[0]) // Extract parent UID
          .collection('children')
          .doc(childId)
          .get();

      if (!childDoc.exists) {
        Logger.error('Child document not found: $childId');
        return;
      }

      final parentUid = childId.split('_')[0];

      await _firestore
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('game_logs')
          .add({
            'game_type': 'vocabulary_drag_drop',
            'session_id': sessionId,
            'story_id': storyId,
            'session_difficulty_start_level': sessionDifficultyStartLevel,
            'session_difficulty_end_level': sessionDifficultyEndLevel,
            'total_words': totalWords,
            'correct_words': correctWords,
            'failed_words': failedWords,
            'accuracy_percentage': accuracyPercentage,
            'total_duration_seconds': totalDurationSeconds,
            'created_at': FieldValue.serverTimestamp(),
            'words_detail': wordsDetail,
          });

      Logger.success('Vocabulary game log saved successfully');
    } catch (e) {
      Logger.error('Failed to save vocabulary game log: $e');
      rethrow;
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getRecentVocabGameLogs(
    String childId,
    int limit,
  ) async {
    try {
      Logger.info('Fetching recent vocab game logs for child: $childId');

      final parentUid = childId.split('_')[0];

      final querySnapshot = await _firestore
          .collection('users')
          .doc(parentUid)
          .collection('children')
          .doc(childId)
          .collection('game_logs')
          .where('game_type', isEqualTo: 'vocabulary_drag_drop')
          .orderBy('created_at', descending: true)
          .limit(limit)
          .get();

      final logs = querySnapshot.docs.map((doc) => doc.data()).toList();

      Logger.info('Fetched ${logs.length} vocabulary game logs');
      return logs;
    } catch (e) {
      Logger.error('Failed to fetch recent vocab game logs: $e');
      return [];
    }
  }
}
