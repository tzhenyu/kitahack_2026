/// Utility for parsing domain insights from AI-generated text blocks.
///
/// The domainInsights string contains one line per development domain,
/// formatted as: "Domain Name (score/100): explanation text"
class InsightsParser {
  /// Domain key to label mapping for matching.
  static const Map<String, String> domainLabels = {
    'language_literacy': 'Language',
    'fine_motor': 'Fine Motor',
    'comprehension': 'Comprehension',
    'persistence': 'Persistence',
    'attention_span': 'Attention',
    'learning_growth': 'Learning',
  };

  /// Extract the insight text for a specific domain from the full text block.
  ///
  /// Searches for lines matching patterns like:
  /// - "Language & Literacy (72/100): Your child traces letters..."
  /// - "Fine Motor (85/100): Strong pencil control..."
  ///
  /// Returns the insight text (without the score prefix), or a fallback message
  /// if the domain is not found or the text block is malformed.
  static String extractDomainInsight(String fullInsights, String domainKey) {
    if (fullInsights.isEmpty) {
      return _fallbackInsight(domainKey);
    }

    // Get the expected label for this domain
    final label = domainLabels[domainKey];
    if (label == null) {
      return _fallbackInsight(domainKey);
    }

    try {
      // Split by newlines and search for a line containing this domain label
      final lines = fullInsights.split('\n');

      for (final line in lines) {
        // Look for lines that start with the domain label and contain a score in parentheses
        // Pattern: "Domain Name (XX/100): explanation"
        if (line.contains(label) &&
            line.contains('(') &&
            line.contains('/100)')) {
          // Extract the part after the colon (the actual insight)
          final colonIndex = line.indexOf(':');
          if (colonIndex > 0) {
            final insight = line.substring(colonIndex + 1).trim();
            if (insight.isNotEmpty) {
              return insight;
            }
          }
        }
      }

      // If not found by exact label match, try a more flexible search
      for (final line in lines) {
        if (line.contains(label) &&
            line.contains('(') &&
            line.contains('/100)')) {
          final colonIndex = line.indexOf(':');
          if (colonIndex > 0) {
            final insight = line.substring(colonIndex + 1).trim();
            if (insight.isNotEmpty) {
              return insight;
            }
          }
        }
      }

      // Fallback if parsing fails
      return _fallbackInsight(domainKey);
    } catch (e) {
      // If any parsing error, return fallback
      return _fallbackInsight(domainKey);
    }
  }

  /// Fallback insight message for when parsing fails or domain not found.
  static String _fallbackInsight(String domainKey) {
    final messages = {
      'language_literacy':
          'Words and reading are building blocks for all learning. Keep playing!',
      'fine_motor':
          'Pencil control improves with practice. Encourage drawing and writing together.',
      'comprehension':
          'Understanding story meanings helps with learning. Read together often.',
      'persistence':
          'Trying again after mistakes teaches resilience. Celebrate effort, not just success.',
      'attention_span':
          'Focusing skills grow with patience. Practice in short, fun sessions.',
      'learning_growth':
          'Taking on new challenges shows your child is growing. Keep it fun!',
    };

    return messages[domainKey] ??
        'Track progress over time to see growth in this skill area.';
  }

  /// Extract the score for a specific domain from the full text block.
  ///
  /// Looks for patterns like "(72/100)" in the line containing the domain.
  /// Returns null if score cannot be extracted.
  static int? extractDomainScore(String fullInsights, String domainKey) {
    if (fullInsights.isEmpty) {
      return null;
    }

    final label = domainLabels[domainKey];
    if (label == null) {
      return null;
    }

    try {
      final lines = fullInsights.split('\n');

      for (final line in lines) {
        if (line.contains(label) &&
            line.contains('(') &&
            line.contains('/100)')) {
          // Extract score from pattern like "(72/100)"
          final scoreMatch = RegExp(r'\((\d+)/100\)').firstMatch(line);
          if (scoreMatch != null && scoreMatch.groupCount >= 1) {
            return int.tryParse(scoreMatch.group(1)!);
          }
        }
      }

      return null;
    } catch (e) {
      return null;
    }
  }
}
