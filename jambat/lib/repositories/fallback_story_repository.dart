import '../models/story_model.dart';
import '../models/story_page.dart';
import '../models/preferences.dart';
import '../services/logger_service.dart';

/// Fallback story repository for graceful degradation when AI generation fails
class FallbackStoryRepository {
  /// Generate a hardcoded fallback story for when Gemini API is unavailable
  /// 
  /// Creates a complete StoryModel without an outline field for backward compatibility.
  /// The outline field defaults to null, allowing old story loading logic to work unchanged.
  /// Fallback stories are marked with metadata['fallback'] = true for identification.
  static StoryModel createFallbackStory(GamePreferences preferences) {
    Logger.warning('Creating fallback story for ${preferences.name}');

    final childName = preferences.name;
    final now = DateTime.now();

    return StoryModel(
      id: 'fallback_${DateTime.now().millisecondsSinceEpoch}',
      title: 'The Adventure of $childName',
      description: 'A magical story about $childName\'s wonderful adventure.',
      pages: [
        StoryPage(
          pageNumber: 1,
          text:
              'Once upon a time, there was a brave child named $childName. $childName lived in a cozy home filled with love and laughter.',
          imageUrl:
              'https://via.placeholder.com/400x300?text=Chapter+1:+Home+Sweet+Home',
          createdAt: now,
        ),
        StoryPage(
          pageNumber: 2,
          text:
              'One sunny morning, $childName discovered a magical door in the garden. "I wonder what\'s behind it?" $childName thought with excitement.',
          imageUrl:
              'https://via.placeholder.com/400x300?text=Chapter+2:+The+Magical+Door',
          createdAt: now,
        ),
        StoryPage(
          pageNumber: 3,
          text:
              'When $childName opened the door, a world of wonder appeared! Colorful flowers, friendly animals, and golden sunshine filled the air.',
          imageUrl:
              'https://via.placeholder.com/400x300?text=Chapter+3:+A+World+of+Wonder',
          createdAt: now,
        ),
        StoryPage(
          pageNumber: 4,
          text:
              'A wise owl greeted $childName: "Welcome! You have shown great ${preferences.values?.first ?? 'kindness'}. Come join us in our magical land!"',
          imageUrl:
              'https://via.placeholder.com/400x300?text=Chapter+4:+The+Wise+Owl',
          createdAt: now,
        ),
        StoryPage(
          pageNumber: 5,
          text:
              '$childName made many new friends and had wonderful adventures. They learned that with courage and ${preferences.values?.first ?? 'kindness'}}, anything is possible.',
          imageUrl:
              'https://via.placeholder.com/400x300?text=Chapter+5:+New+Friends',
          createdAt: now,
        ),
        StoryPage(
          pageNumber: 6,
          text:
              'As the sun set, $childName said goodbye to their new friends. But they knew this was not the end of the adventure—just the beginning!',
          imageUrl:
              'https://via.placeholder.com/400x300?text=Chapter+6:+Sunset+Goodbye',
          createdAt: now,
        ),
        StoryPage(
          pageNumber: 7,
          text:
              'And so, $childName returned home with wonderful memories and a heart full of joy. The magical world would always be waiting, ready for the next adventure!',
          imageUrl:
              'https://via.placeholder.com/400x300?text=Chapter+7:+The+End',
          createdAt: now,
        ),
      ],
      sessionType: 'storybook',
      metadata: {
        'fallback': true,
        'child_name': childName,
        'difficulty': preferences.difficulty,
      },
      ready: true,
      priority: 2,
      createdAt: now,
    );
  }

  /// Generate a short fallback story for emergency scenarios
  ///
  /// Creates a minimal StoryModel (3 pages) without an outline field for backward compatibility.
  /// The outline field defaults to null, ensuring compatibility with existing code.
  /// Emergency stories are marked with metadata['emergency'] = true for identification.
  static StoryModel createEmergencyStory(GamePreferences preferences) {
    Logger.warning('Creating emergency fallback story');

    final childName = preferences.name;
    final now = DateTime.now();

    return StoryModel(
      id: 'emergency_${DateTime.now().millisecondsSinceEpoch}',
      title: 'A Quick Adventure',
      description: 'A short, delightful story for $childName.',
      pages: [
        StoryPage(
          pageNumber: 1,
          text:
              'Hello $childName! Once upon a time, there was a curious little bear exploring a sunny forest.',
          imageUrl:
              'https://via.placeholder.com/400x300?text=Little+Bear+Explores',
          createdAt: now,
        ),
        StoryPage(
          pageNumber: 2,
          text:
              'The bear found a sparkling stream, made a new friend (a friendly fish!), and learned that kindness makes the world brighter.',
          imageUrl: 'https://via.placeholder.com/400x300?text=Bear+Meets+Fish',
          createdAt: now,
        ),
        StoryPage(
          pageNumber: 3,
          text:
              'The End! Remember, $childName, you are wonderful just like the brave little bear! 🌟',
          imageUrl: 'https://via.placeholder.com/400x300?text=The+End',
          createdAt: now,
        ),
      ],
      sessionType: 'storybook',
      metadata: {'fallback': true, 'emergency': true, 'child_name': childName},
      ready: true,
      priority: 1,
      createdAt: now,
    );
  }
}
