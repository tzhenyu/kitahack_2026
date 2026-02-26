import '../models/story_model.dart';
import '../models/preferences.dart';

/// Core story repository interface for interactive story creation and management.
///
/// Defines the contract for story lifecycle operations:
/// - Story outline generation
/// - Narrative and image generation in parallel
/// - Audio narration with word timings
/// - Image upload and storage
/// - Caching to Firestore
/// - Session logging and history tracking
abstract class StoryRepository {
  /// Fetch a story from the buffer by session ID
  Future<StoryModel?> fetchStoryFromBuffer(
    String parentUid,
    String childId,
    String sessionId,
  );

  /// Generate a new story based on preferences
  Future<StoryModel?> generateNewStory(
    GamePreferences preferences, {
    String? contextTag,
  });

  /// Cache a story to Firestore
  Future<void> cacheStory(String parentUid, String childId, StoryModel story);

  /// Save game session log (engagement metrics)
  Future<void> saveSessionLog(
    String childId,
    String storyId, {
    required double engagementScore,
    required int durationSeconds,
    required int pagesRead,
    String? drawingUrl,
  });

  /// List all ready stories in the buffer
  Future<List<StoryModel>> listBufferStories(String childId);

  /// Get story by ID
  Future<StoryModel?> getStory(String storyId);

  /// Delete a story from buffer
  Future<void> deleteStory(String storyId);

  /// Fetch all stories read by a child (with session logs)
  Future<List<Map<String, dynamic>>> fetchStoryHistory(String childId);

  /// Mark a story as completed by the child (after finishing story + vocabulary game)
  Future<bool> markStoryAsCompleted(
    String parentUid,
    String childId,
    String storyId,
  );
}
