import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/vocabulary_word.dart';
import '../repositories/vocabulary_repository.dart';
import '../repositories/story_repository.dart';
import '../services/logger_service.dart';
import '../services/text_to_speech_service.dart';

/// Game phases for trace + confirm vocabulary game.
enum GamePhase { loading, tracing, multipleChoice, success, failure }

/// ViewModel for the vocabulary trace + confirm game.
///
/// Manages game state, difficulty progression, timing, and metrics collection.
class VocabularyGameViewModel extends ChangeNotifier {
  final VocabularyRepository _vocabularyRepository;
  final StoryRepository _storyRepository;
  final TextToSpeechService _ttsService;

  // State
  bool _isLoading = false;
  String? _errorMessage;
  String _languageCode = 'en'; // Default language
  List<VocabularyWord> _allWords = [];
  List<VocabularyWord> _selectedWords = [];
  int _currentWordIndex = 0;
  int _correctAnswers = 0;
  int _failedAttempts = 0;
  int _consecutiveSuccesses = 0;
  int _currentDifficultyLevel = 2; // 1=easy(30s), 2=medium(20s), 3=hard(10s)
  int _sessionDifficultyStartLevel = 2;
  int _currentRetryCount = 0;
  bool _isGameComplete = false;

  // Game phase
  GamePhase _currentPhase = GamePhase.loading;

  // Tracing metrics
  double _tracingCoveragePercentage = 0.0;
  int _tracingDurationSeconds = 0;
  bool _tracingCompleted = false;

  // Multiple choice state
  List<String> _multipleChoiceOptions = [];
  int _tapAnswerTimeSeconds = 0;
  bool _tapAnswerCorrect = false;

  // Timer
  Timer? _timer;
  int _timeRemainingMs = 0;
  DateTime? _wordStartTime;
  DateTime? _gameStartTime;

  // Callback for PageView synchronization
  Function(int pageIndex)? _onPageChangeRequested;

  // Storage for metrics
  final List<Map<String, dynamic>> _wordsMetrics = [];

  VocabularyGameViewModel({
    required VocabularyRepository vocabularyRepository,
    required StoryRepository storyRepository,
    required TextToSpeechService ttsService,
  }) : _vocabularyRepository = vocabularyRepository,
       _storyRepository = storyRepository,
       _ttsService = ttsService;

  // Public getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  GamePhase get currentPhase => _currentPhase;
  int get currentWordIndex => _currentWordIndex;
  int get correctAnswers => _correctAnswers;
  int get failedAttempts => _failedAttempts;
  int get totalWords => _selectedWords.length;
  int get timeRemainingMs => _timeRemainingMs;
  int get currentDifficulty => _currentDifficultyLevel;
  bool get hasNextWord => _currentWordIndex < _selectedWords.length - 1;
  bool get canRetry => _currentRetryCount == 0;
  bool get isTimeExpired => _timeRemainingMs <= 0;
  bool get isGameComplete => _isGameComplete;
  double get tracingCoveragePercentage => _tracingCoveragePercentage;
  bool get tracingCompleted => _tracingCompleted;
  List<String> get multipleChoiceOptions =>
      List.unmodifiable(_multipleChoiceOptions);
  List<VocabularyWord> get allWords => List.unmodifiable(_allWords);

  VocabularyWord? get currentWord =>
      _selectedWords.isNotEmpty && _currentWordIndex < _selectedWords.length
      ? _selectedWords[_currentWordIndex]
      : null;

  double get gameProgress =>
      totalWords > 0 ? (_currentWordIndex + 1) / totalWords : 0.0;

  String get timeDisplayText {
    final seconds = (_timeRemainingMs / 1000).ceil();
    return '${seconds}s';
  }

  /// Get timer duration in seconds based on difficulty level.
  int _getTimerDuration(int difficultyLevel) {
    switch (difficultyLevel) {
      case 1:
        return 30; // Easy
      case 2:
        return 20; // Medium
      case 3:
        return 10; // Hard
      default:
        return 20;
    }
  }

  /// Register callback for PageView synchronization.
  void setPageChangeCallback(Function(int) callback) {
    _onPageChangeRequested = callback;
  }

  /// Load vocabulary game for a story.
  Future<void> loadVocabularyGame(
    String parentUid,
    String childId,
    String sessionId,
    int initialDifficultyLevel,
  ) async {
    _setLoading(true);
    _clearError();

    try {
      Logger.info('Loading vocabulary game...');

      // Fetch story with vocabulary words
      final story = await _storyRepository.fetchStoryFromBuffer(
        parentUid,
        childId,
        sessionId,
      );

      if (story == null || story.outline == null) {
        throw Exception('Story or outline not found');
      }

      _allWords = story.outline!.vocabularyWords;

      // Get language code from story metadata
      _languageCode = story.metadata?['language_code'] as String? ?? 'en';

      if (_allWords.length < 3) {
        throw Exception(
          'Not enough vocabulary words (found ${_allWords.length}, need at least 3)',
        );
      }

      Logger.info('Found ${_allWords.length} vocabulary words');

      // Randomly select 3-5 words
      _selectedWords = _selectRandomWords(_allWords, min: 3, max: 5);
      Logger.info('Selected ${_selectedWords.length} words for game');

      // Set initial difficulty
      _currentDifficultyLevel = initialDifficultyLevel.clamp(1, 3);
      _sessionDifficultyStartLevel = _currentDifficultyLevel;

      // Reset game state
      _correctAnswers = 0;
      _failedAttempts = 0;
      _consecutiveSuccesses = 0;
      _isGameComplete = false;
      _wordsMetrics.clear();

      // Start first word
      _currentWordIndex = 0;
      _gameStartTime = DateTime.now();
      _startWord();

      Logger.success('Vocabulary game loaded successfully');
    } catch (e) {
      Logger.error('Failed to load vocabulary game: $e');
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Select random words from all vocabulary words.
  List<VocabularyWord> _selectRandomWords(
    List<VocabularyWord> allWords, {
    required int min,
    required int max,
  }) {
    final count = min + Random().nextInt(max - min + 1);
    final shuffled = List<VocabularyWord>.from(allWords)..shuffle();
    return shuffled.take(count.clamp(min, allWords.length)).toList();
  }

  /// Start a new word with timer.
  void _startWord() {
    final word = currentWord;
    if (word == null) return;

    // Reset word state
    _currentRetryCount = 0;
    _tracingCoveragePercentage = 0.0;
    _tracingDurationSeconds = 0;
    _tracingCompleted = false;
    _tapAnswerTimeSeconds = 0;
    _tapAnswerCorrect = false;
    _multipleChoiceOptions = [];
    _currentPhase = GamePhase.tracing;
    _wordStartTime = DateTime.now();

    final timerSeconds = _getTimerDuration(_currentDifficultyLevel);
    _startTimer(timerSeconds);

    Logger.info(
      'Started word ${_currentWordIndex + 1}/${totalWords}: "${word.word}" '
      '(difficulty: $_currentDifficultyLevel, timer: ${timerSeconds}s)',
    );

    notifyListeners();
  }

  /// Start countdown timer.
  void _startTimer(int seconds) {
    _stopTimer();
    _timeRemainingMs = seconds * 1000;

    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      _timeRemainingMs -= 100;

      if (_timeRemainingMs <= 0) {
        _timeRemainingMs = 0;
        _onTimerExpired();
        timer.cancel();
      }

      notifyListeners();
    });
  }

  /// Stop timer.
  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  /// Handle timer expiration.
  void _onTimerExpired() {
    Logger.info('Timer expired for word: ${currentWord?.word}');

    if (_currentPhase == GamePhase.tracing) {
      _handleTracingTimeout();
    }
  }

  /// Handle tracing phase timeout.
  void _handleTracingTimeout() {
    _tracingDurationSeconds = _getTimerDuration(_currentDifficultyLevel);

    if (_tracingCoveragePercentage < 60.0) {
      // Insufficient coverage = failed attempt
      Logger.info(
        'Tracing timeout with insufficient coverage: ${_tracingCoveragePercentage.toStringAsFixed(1)}%',
      );
      _tracingCompleted = false;

      if (canRetry) {
        _currentPhase = GamePhase.failure;
        notifyListeners();
      } else {
        _handleWordFailure();
      }
    } else {
      // Sufficient coverage, proceed to tap question
      Logger.info(
        'Tracing timeout with sufficient coverage: ${_tracingCoveragePercentage.toStringAsFixed(1)}%',
      );
      _tracingCompleted = true;
      _transitionToMultipleChoice();
    }
  }

  /// Show retry option when timer expires.
  void _showRetryOption() {
    _currentPhase = GamePhase.failure;
    notifyListeners();
  }

  /// Move to next word or finish game.
  void _moveToNextWord() {
    if (hasNextWord) {
      _currentWordIndex++;
      _onPageChangeRequested?.call(_currentWordIndex);
      _startWord();
      notifyListeners();
    } else {
      _stopTimer();
      _isGameComplete = true;
      Logger.info('Game complete!');
      notifyListeners();
    }
  }

  /// Update tracing coverage percentage.
  /// Called by WordTraceWidget when coverage changes.
  void updateTracingCoverage(double percentage) {
    _tracingCoveragePercentage = percentage;

    // Auto-advance when 60% coverage reached
    if (percentage >= 60.0 &&
        !_tracingCompleted &&
        _currentPhase == GamePhase.tracing) {
      _tracingCompleted = true;
      _tracingDurationSeconds = _wordStartTime != null
          ? DateTime.now().difference(_wordStartTime!).inSeconds
          : 0;

      Logger.info(
        'Tracing completed: ${_tracingCoveragePercentage.toStringAsFixed(1)}% coverage in ${_tracingDurationSeconds}s',
      );

      _transitionToMultipleChoice();
    }

    notifyListeners();
  }

  /// Transition from tracing to multiple choice phase.
  void _transitionToMultipleChoice() {
    _stopTimer();
    _currentPhase = GamePhase.multipleChoice;
    _multipleChoiceOptions = _generateMultipleChoiceOptions();
    _wordStartTime = DateTime.now(); // Reset for tap timing

    Logger.info(
      'Transitioned to multiple choice with options: $_multipleChoiceOptions',
    );
    notifyListeners();
  }

  /// Generate 3 multiple choice options (1 correct + 2 distractors).
  List<String> _generateMultipleChoiceOptions() {
    final correctWord = currentWord?.word ?? '';
    final options = <String>[correctWord];

    // Get other words from session as distractors
    final otherWords = _selectedWords
        .where((w) => w.word != correctWord)
        .map((w) => w.word)
        .toList();

    if (otherWords.length >= 2) {
      otherWords.shuffle();
      options.addAll(otherWords.take(2));
    } else {
      // Not enough words, generate phonetic variations
      while (options.length < 3) {
        options.add(_generateDistractor(correctWord));
      }
    }

    options.shuffle();
    return options;
  }

  /// Generate a phonetically similar distractor word.
  String _generateDistractor(String word) {
    // Simple distractor generation - replace one letter
    if (word.isEmpty) return 'word';

    final chars = word.split('');
    final index = Random().nextInt(chars.length);
    final replacements = 'abcdefghijklmnopqrstuvwxyz'.split('');
    replacements.shuffle();

    chars[index] = replacements.first;
    return chars.join('');
  }

  /// Submit tap answer from multiple choice.
  /// Called by VocabMultipleChoiceWidget when user taps an option.
  Future<void> submitTapAnswer(String selectedWord, bool isCorrect) async {
    _tapAnswerTimeSeconds = _wordStartTime != null
        ? DateTime.now().difference(_wordStartTime!).inSeconds
        : 0;
    _tapAnswerCorrect = isCorrect;

    final totalTimeTaken = _tracingDurationSeconds + _tapAnswerTimeSeconds;

    Logger.info(
      'Tap answer: "$selectedWord" (correct: $isCorrect, tap time: ${_tapAnswerTimeSeconds}s)',
    );

    if (isCorrect) {
      _handleWordSuccess(totalTimeTaken);
    } else {
      if (canRetry) {
        _currentPhase = GamePhase.failure;
        notifyListeners();
      } else {
        _handleWordFailure(totalTimeTaken);
      }
    }
  }

  /// Handle successful word completion.
  void _handleWordSuccess(int totalTimeTaken) {
    _correctAnswers++;
    _consecutiveSuccesses++;

    _wordsMetrics.add({
      'word': currentWord?.word ?? '',
      'success': true,
      'time_taken_seconds': totalTimeTaken,
      'tracing_completion_percentage': _tracingCoveragePercentage,
      'tracing_duration_seconds': _tracingDurationSeconds,
      'tap_answer_correct': _tapAnswerCorrect,
      'tap_answer_time_seconds': _tapAnswerTimeSeconds,
      'difficulty_level': _currentDifficultyLevel,
      'retry_count': _currentRetryCount,
      'attempt_number': _currentWordIndex + 1,
    });

    Logger.success('Word completed: ${currentWord?.word}');

    // Check for difficulty progression
    _checkDifficultyProgression();

    // Show definition
    _currentPhase = GamePhase.success;
    notifyListeners();

    // Auto-advance after delay
    Future.delayed(const Duration(seconds: 3), () {
      _moveToNextWord();
    });
  }

  /// Handle word failure (with metrics).
  void _handleWordFailure([int? totalTimeTaken]) {
    _failedAttempts++;
    _consecutiveSuccesses = 0;

    final timeTaken =
        totalTimeTaken ??
        (_wordStartTime != null
            ? DateTime.now().difference(_wordStartTime!).inSeconds
            : 0);

    _wordsMetrics.add({
      'word': currentWord?.word ?? '',
      'success': false,
      'time_taken_seconds': timeTaken,
      'tracing_completion_percentage': _tracingCoveragePercentage,
      'tracing_duration_seconds': _tracingDurationSeconds,
      'tap_answer_correct': _tapAnswerCorrect,
      'tap_answer_time_seconds': _tapAnswerTimeSeconds,
      'difficulty_level': _currentDifficultyLevel,
      'retry_count': _currentRetryCount,
      'attempt_number': _currentWordIndex + 1,
    });

    Logger.info('Word failed: ${currentWord?.word}');

    // Move to next word after delay
    Future.delayed(const Duration(seconds: 2), () {
      _moveToNextWord();
    });
  }

  /// Check and update difficulty level based on consecutive successes.
  void _checkDifficultyProgression() {
    if (_consecutiveSuccesses >= 2 && _currentDifficultyLevel < 3) {
      _currentDifficultyLevel++;
      _consecutiveSuccesses = 0; // Reset counter
      Logger.info('Difficulty increased to level $_currentDifficultyLevel');
    }
  }

  /// Request retry with 15s timer.
  Future<void> requestRetry() async {
    if (!canRetry) return;

    _currentRetryCount++;
    _tracingCoveragePercentage = 0.0;
    _tracingDurationSeconds = 0;
    _tracingCompleted = false;
    _tapAnswerTimeSeconds = 0;
    _tapAnswerCorrect = false;
    _multipleChoiceOptions = [];
    _currentPhase = GamePhase.tracing;

    Logger.info('Retry requested for word: ${currentWord?.word}');

    _startTimer(15); // 15 second retry timer
    notifyListeners();
  }

  /// Skip current word.
  Future<void> skipWord() async {
    Logger.info('Word skipped: ${currentWord?.word}');
    _handleWordFailure();
  }

  /// Finish game and save metrics.
  Future<void> finishGame(
    String parentUid,
    String childId,
    String sessionId,
    String storyId,
  ) async {
    _stopTimer();

    try {
      final totalDuration = _gameStartTime != null
          ? DateTime.now().difference(_gameStartTime!).inSeconds
          : 0;

      final accuracyPercentage = totalWords > 0
          ? (_correctAnswers / totalWords) * 100
          : 0.0;

      await _vocabularyRepository.saveVocabSessionLog(
        parentUid: parentUid,
        childId: childId,
        sessionId: sessionId,
        storyId: storyId,
        sessionDifficultyStartLevel: _sessionDifficultyStartLevel,
        sessionDifficultyEndLevel: _currentDifficultyLevel,
        totalWords: totalWords,
        correctWords: _correctAnswers,
        failedWords: _failedAttempts,
        accuracyPercentage: accuracyPercentage,
        totalDurationSeconds: totalDuration,
        wordsDetail: _wordsMetrics,
      );

      Logger.success(
        'Game finished: $correctAnswers/$totalWords correct (${accuracyPercentage.toStringAsFixed(1)}%)',
      );

      // Mark parent story as completed
      final marked = await _storyRepository.markStoryAsCompleted(
        parentUid,
        childId,
        sessionId,
      );
      if (marked) {
        Logger.success('Story marked as completed: $sessionId');
      } else {
        Logger.warning('Failed to mark story as completed: $sessionId');
      }
    } catch (e) {
      Logger.error('Failed to complete game: $e');
      // Don't throw - game is still complete
    }
  }

  // Private helpers
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  /// Play audio pronunciation of current word.
  Future<void> playWordAudio() async {
    final word = currentWord;
    if (word == null) return;

    try {
      await _ttsService.speakWord(word.word, _languageCode);
      Logger.info('Playing audio for word: ${word.word}');
    } catch (e) {
      Logger.error('Failed to play word audio: $e');
    }
  }

  @override
  void dispose() {
    _stopTimer();
    _ttsService.stop();
    super.dispose();
  }
}
