class WordTiming {
  final String word;
  final int startMs;
  final int endMs;

  const WordTiming({
    required this.word,
    required this.startMs,
    required this.endMs,
  });

  factory WordTiming.fromMap(Map<String, dynamic> map) {
    return WordTiming(
      word: map['word'] as String,
      startMs: map['start_ms'] as int,
      endMs: map['end_ms'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {'word': word, 'start_ms': startMs, 'end_ms': endMs};
  }

  @override
  String toString() =>
      'WordTiming(word: $word, startMs: ${startMs}ms, endMs: ${endMs}ms)';
}
