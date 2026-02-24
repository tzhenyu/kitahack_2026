/// Represents a character with visual and personality traits for story consistency.
class CharacterDescription {
  /// Unique identifier for the character.
  final String name;

  /// Detailed physical description for visual consistency.
  /// Includes age, skin tone, hair, clothing, and distinguishing features.
  final String appearance;

  /// Key personality traits (e.g., "curious, brave, kind").
  final String personality;

  /// Character's role in the story
  /// ("protagonist", "mentor", "antagonist", "sidekick").
  final String role;

  /// Art style notes for image generation consistency
  /// (e.g., "children's book style, friendly expression").
  final String visualReference;

  /// Creates a new character description.
  CharacterDescription({
    required this.name,
    required this.appearance,
    required this.personality,
    required this.role,
    required this.visualReference,
  });

  /// Formats character data for use in image generation prompts.
  ///
  /// Returns a string in the format: "{name}: {appearance}, {visualReference}"
  String toPromptText() {
    return '$name: $appearance, $visualReference';
  }

  /// Serializes the character to a map for Firestore storage.
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'appearance': appearance,
      'personality': personality,
      'role': role,
      'visual_reference': visualReference,
    };
  }

  /// Deserializes a character from a Firestore map.
  factory CharacterDescription.fromMap(Map<String, dynamic> map) {
    return CharacterDescription(
      name: map['name'] as String? ?? '',
      appearance: map['appearance'] as String? ?? '',
      personality: map['personality'] as String? ?? '',
      role: map['role'] as String? ?? '',
      visualReference: map['visual_reference'] as String? ?? '',
    );
  }

  @override
  String toString() => 'CharacterDescription(name: $name, role: $role)';
}
