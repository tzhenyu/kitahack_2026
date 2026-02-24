import '../models/word_timing.dart';
import 'logger_service.dart';

class WordTimingService {
  /// Calculate word timings based on text and total audio duration
  static List<WordTiming> calculateWordTimings(String text, int totalMs) {
    // Split text into words, removing punctuation but keeping track of original words
    final words = text
        .split(RegExp(r'\s+'))
        .where((word) => word.trim().isNotEmpty)
        .map((word) => word.replaceAll(RegExp(r'[^\w]'), '').trim())
        .where((word) => word.isNotEmpty)
        .toList();

    if (words.isEmpty) return [];

    final timings = <WordTiming>[];
    final avgWordDuration = totalMs ~/ words.length;

    Logger.info(
      'Calculating timings for ${words.length} words over ${totalMs}ms (avg: ${avgWordDuration}ms per word)',
    );

    for (int i = 0; i < words.length; i++) {
      final startMs = i * avgWordDuration;
      final endMs = (i + 1) * avgWordDuration;

      timings.add(
        WordTiming(
          word: words[i],
          startMs: startMs,
          endMs: endMs.clamp(0, totalMs),
        ),
      );
    }

    Logger.info('Generated ${timings.length} word timings');
    return timings;
  }

  /// Find the index of the word that should be highlighted at the given time
  static int? findWordIndexAtTime(List<WordTiming> timings, int currentMs) {
    for (int i = 0; i < timings.length; i++) {
      if (currentMs >= timings[i].startMs && currentMs <= timings[i].endMs) {
        return i;
      }
    }
    return null;
  }
}
