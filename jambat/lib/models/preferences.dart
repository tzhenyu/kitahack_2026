import 'child_profile.dart';

class GamePreferences extends ChildProfile {
  final String difficulty; // "easy", "medium", "hard"
  final List<String> themes; // ["animals", "adventures", "science", etc.]
  final String contentType; // "storybook", "puzzle", "interactive"
  final int? preferredDurationMinutes; // How long should a session last
  final List<String>? favoritedTopics; // Topics child has engaged with
  final bool enableImages; // Whether to generate images
  final bool enableAudio; // Whether to generate audio narration
  final String?
  culturalSetting; // Inferred from device country + language (e.g., "Malaysian urban")

  GamePreferences({
    required String name,
    String? id,
    String? motherTongue,
    List<String>? values,
    Map<String, dynamic>? tripContext,
    DateTime? dob,
    String? avatarUrl,
    DateTime? createdAt,
    bool? isActive,
    this.difficulty = 'medium',
    this.themes = const [],
    this.contentType = 'storybook',
    this.preferredDurationMinutes,
    this.favoritedTopics,
    this.enableImages = true,
    this.enableAudio = true,
    this.culturalSetting,
  }) : super(
         id: id,
         name: name,
         dob: dob,
         avatarUrl: avatarUrl,
         motherTongue: motherTongue,
         values: values,
         tripContext: tripContext,
         createdAt: createdAt,
         isActive: isActive,
       );

  factory GamePreferences.fromChildProfile(
    ChildProfile profile, {
    String difficulty = 'medium',
    List<String> themes = const [],
    String contentType = 'storybook',
    int? preferredDurationMinutes,
    List<String>? favoritedTopics,
    bool enableImages = true,
    bool enableAudio = true,
    String? culturalSetting,
  }) {
    return GamePreferences(
      id: profile.id,
      name: profile.name,
      dob: profile.dob,
      avatarUrl: profile.avatarUrl,
      motherTongue: profile.motherTongue,
      values: profile.values,
      tripContext: profile.tripContext,
      createdAt: profile.createdAt,
      isActive: profile.isActive,
      difficulty: difficulty,
      themes: themes,
      contentType: contentType,
      preferredDurationMinutes: preferredDurationMinutes,
      favoritedTopics: favoritedTopics,
      enableImages: enableImages,
      enableAudio: enableAudio,
      culturalSetting: culturalSetting,
    );
  }

  factory GamePreferences.fromMap(Map<String, dynamic> map, String id) {
    final baseProfile = ChildProfile.fromMap(map, id);

    return GamePreferences(
      id: baseProfile.id,
      name: baseProfile.name,
      dob: baseProfile.dob,
      avatarUrl: baseProfile.avatarUrl,
      motherTongue: baseProfile.motherTongue,
      values: baseProfile.values,
      tripContext: baseProfile.tripContext,
      createdAt: baseProfile.createdAt,
      isActive: baseProfile.isActive,
      difficulty: map['difficulty'] as String? ?? 'medium',
      themes: map['themes'] == null
          ? []
          : List<String>.from(map['themes'] as List),
      contentType: map['content_type'] as String? ?? 'storybook',
      preferredDurationMinutes: map['preferred_duration_minutes'] as int?,
      favoritedTopics: map['favorited_topics'] == null
          ? null
          : List<String>.from(map['favorited_topics'] as List),
      enableImages: map['enable_images'] as bool? ?? true,
      enableAudio: map['enable_audio'] as bool? ?? true,
      culturalSetting: map['cultural_setting'] as String?,
    );
  }

  @override
  Map<String, dynamic> toMap() {
    final baseMap = super.toMap();
    return {
      ...baseMap,
      'difficulty': difficulty,
      'themes': themes,
      'content_type': contentType,
      if (preferredDurationMinutes != null)
        'preferred_duration_minutes': preferredDurationMinutes,
      if (favoritedTopics != null) 'favorited_topics': favoritedTopics,
      'enable_images': enableImages,
      'enable_audio': enableAudio,
      if (culturalSetting != null) 'cultural_setting': culturalSetting,
    };
  }
}
