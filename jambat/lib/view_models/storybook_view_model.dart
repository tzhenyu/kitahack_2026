import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/story_model.dart';
import '../models/story_page.dart';
import '../models/preferences.dart';
import '../repositories/story_repository.dart';
import '../repositories/fallback_story_repository.dart';
import '../services/logger_service.dart';
import '../services/word_timing_service.dart';

class StoryViewModel extends ChangeNotifier {
  final StoryRepository _repository;
  late final AudioPlayer _audioPlayer;

  StoryModel? _currentStory;
  int _currentPageIndex = 0;
  bool _isLoading = false;
  String? _errorMessage;
  String? _progressMessage; // Progress indicator for story generation phases
  bool _isPlaying = false;
  double _audioProgress = 0.0;
  int _startTime = 0; // For session duration tracking
  int? _highlightedWordIndex; // Index of currently highlighted word

  // Getters
  StoryModel? get currentStory => _currentStory;
  int get currentPageIndex => _currentPageIndex;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get progressMessage => _progressMessage;
  bool get isPlaying => _isPlaying;
  double get audioProgress => _audioProgress;
  int get sessionDuration => DateTime.now().millisecondsSinceEpoch - _startTime;
  int? get highlightedWordIndex => _highlightedWordIndex;

  // Computed properties
  StoryPage? get currentPage =>
      _currentStory != null && _currentPageIndex < _currentStory!.pages.length
      ? _currentStory!.pages[_currentPageIndex]
      : null;

  int get totalPages => _currentStory?.pageCount ?? 0;
  bool get hasNextPage => _currentPageIndex < totalPages - 1;
  bool get hasPreviousPage => _currentPageIndex > 0;
  double get readingProgress =>
      totalPages > 0 ? (_currentPageIndex + 1) / totalPages : 0.0;

  StoryViewModel({required StoryRepository repository})
    : _repository = repository {
    _audioPlayer = AudioPlayer();
    _setupAudioListeners();
  }

  /// Setup audio player listeners for progress tracking
  void _setupAudioListeners() {
    _audioPlayer.positionStream.listen((position) {
      if (_audioPlayer.duration != null &&
          _audioPlayer.duration!.inMilliseconds > 0) {
        final progress =
            position.inMilliseconds / _audioPlayer.duration!.inMilliseconds;
        updateAudioProgress(progress);

        // Update highlighted word index based on audio position
        if (currentPage?.wordTimings != null) {
          final newHighlightedIndex = WordTimingService.findWordIndexAtTime(
            currentPage!.wordTimings!,
            position.inMilliseconds,
          );

          if (newHighlightedIndex != _highlightedWordIndex) {
            _highlightedWordIndex = newHighlightedIndex;
            if (_highlightedWordIndex != null) {
              final word =
                  currentPage!.wordTimings![_highlightedWordIndex!].word;
              Logger.info(
                'Highlighting word $_highlightedWordIndex: "$word" at ${position.inMilliseconds}ms',
              );
            }
            notifyListeners();
          }
        }
      }
    });

    _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        pauseAudio();
        Logger.info('Audio playback completed');
      }
    });
  }

  /// Load a story from the buffer
  Future<void> loadStory(
    String parentUid,
    String childId,
    String sessionId,
  ) async {
    _setLoading(true);
    _clearError();
    _startTime = DateTime.now().millisecondsSinceEpoch;

    try {
      Logger.info('Loading story: $sessionId');
      var story = await _repository.fetchStoryFromBuffer(
        parentUid,
        childId,
        sessionId,
      );

      if (story == null) {
        Logger.warning('Story not found, using fallback');
        // Use a default preferences for fallback
        final fallbackPrefs = GamePreferences(name: 'Child');
        story = FallbackStoryRepository.createFallbackStory(fallbackPrefs);
      }

      _currentStory = story;
      _currentPageIndex = 0;
      Logger.info('Story loaded successfully: ${story.title}');
    } catch (e) {
      _setError('Error loading story: $e');
      Logger.error('Exception while loading story: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Generate and load a new story
  /// Tracks progress through three phases:
  /// 1. Creating story structure (outline with characters)
  /// 2. Generating content (narrative, images, audio in parallel)
  /// 3. Finalizing story (mapping and assembly)
  Future<void> generateNewStory(
    String parentUid,
    String childId,
    GamePreferences preferences, {
    String? contextTag,
  }) async {
    _setLoading(true);
    _clearError();
    _setProgressMessage('Creating story structure...');
    _startTime = DateTime.now().millisecondsSinceEpoch;

    try {
      Logger.info('Generating new story...');

      // Phase 1: Outline generation (happens in repository)
      _setProgressMessage('Creating story structure...');

      // Phase 2: Parallel generation (happens in repository)
      // Update message after short delay to show phase 2
      Future.delayed(Duration(milliseconds: 500), () {
        if (_isLoading) {
          _setProgressMessage(
            'Generating content (narrative, images, audio)...',
          );
        }
      });

      var story = await _repository.generateNewStory(
        preferences,
        contextTag: contextTag,
      );

      if (story == null) {
        Logger.warning('Story generation failed, using fallback');
        _setProgressMessage('Loading backup story...');
        story = FallbackStoryRepository.createFallbackStory(preferences);

        // Cache the fallback story so it can be retrieved later
        try {
          await _repository.cacheStory(parentUid, childId, story);
          Logger.info('Fallback story cached: ${story.id}');
        } catch (cacheError) {
          Logger.error('Failed to cache fallback story: $cacheError');
          // Continue anyway - the story is still in memory
        }
      } else {
        // Phase 3: Finalizing (happens in repository)
        _setProgressMessage('Finalizing your story...');

        // Cache the story
        await _repository.cacheStory(parentUid, childId, story);
        Logger.info('Story generated and cached: ${story.title}');
      }

      _currentStory = story;
      _currentPageIndex = 0;
      _clearProgressMessage();
    } catch (e) {
      Logger.error('Exception while generating story: $e');
      Logger.info('Using emergency fallback story');
      _setProgressMessage('Using emergency backup story...');

      // Use emergency fallback
      _currentStory = FallbackStoryRepository.createEmergencyStory(preferences);
      _currentPageIndex = 0;

      // Cache the emergency story so it can be retrieved later
      try {
        await _repository.cacheStory(parentUid, childId, _currentStory!);
        Logger.info('Emergency story cached: ${_currentStory!.id}');
      } catch (cacheError) {
        Logger.error('Failed to cache emergency story: $cacheError');
        // Continue anyway - the story is still in memory
      }

      _clearProgressMessage();
    } finally {
      _setLoading(false);
    }
  }

  /// Navigate to the next page
  void nextPage() {
    if (hasNextPage) {
      _currentPageIndex++;
      Logger.info('Navigated to page ${_currentPageIndex + 1}');
      notifyListeners();
    }
  }

  /// Navigate to the previous page
  void previousPage() {
    if (hasPreviousPage) {
      _currentPageIndex--;
      Logger.info('Navigated to page ${_currentPageIndex + 1}');
      notifyListeners();
    }
  }

  /// Jump to a specific page
  void goToPage(int pageIndex) {
    if (pageIndex >= 0 && pageIndex < totalPages) {
      _currentPageIndex = pageIndex;
      _highlightedWordIndex = null; // Reset highlighting when changing pages
      Logger.info('Jumped to page ${_currentPageIndex + 1}');
      notifyListeners();
    }
  }

  /// Toggle audio playback
  Future<void> toggleAudioPlayback() async {
    if (_isPlaying) {
      await pauseAudio();
    } else {
      await playAudio();
    }
  }

  /// Start audio playback
  Future<void> playAudio() async {
    try {
      final page = currentPage;
      if (page?.audioUrl == null || page!.audioUrl!.isEmpty) {
        _setError('Audio not available for this page');
        Logger.warning('No audio URL for page ${_currentPageIndex + 1}');
        return;
      }

      // Update UI immediately
      _isPlaying = true;
      _clearError();
      notifyListeners();

      Logger.info('Loading audio from: ${page.audioUrl}');
      await _audioPlayer.setUrl(page.audioUrl!);
      await _audioPlayer.play();

      Logger.info('Audio playback started');
    } catch (e) {
      _isPlaying = false;
      _setError('Failed to play audio: $e');
      Logger.error('Audio playback error: $e');
      notifyListeners();
    }
  }

  /// Pause audio playback
  Future<void> pauseAudio() async {
    try {
      // Update UI immediately
      _isPlaying = false;
      _highlightedWordIndex = null; // Reset highlighting when pausing
      notifyListeners();

      await _audioPlayer.pause();
      Logger.info('Audio playback paused');
    } catch (e) {
      _isPlaying = true;
      Logger.error('Failed to pause audio: $e');
      notifyListeners();
    }
  }

  /// Update audio progress (0.0 to 1.0)
  void updateAudioProgress(double progress) {
    _audioProgress = progress.clamp(0.0, 1.0);
    notifyListeners();
  }

  /// Complete the story and save session log
  Future<void> finishStory(String childId) async {
    if (_currentStory == null) {
      Logger.warning('No story loaded - cannot finish');
      return;
    }

    try {
      Logger.info('Finishing story: ${_currentStory!.id}');

      final engagementScore = (readingProgress * 100).toDouble();
      final durationSeconds = sessionDuration ~/ 1000;
      final pagesRead = _currentPageIndex + 1;

      await _repository.saveSessionLog(
        childId,
        _currentStory!.id,
        engagementScore: engagementScore,
        durationSeconds: durationSeconds,
        pagesRead: pagesRead,
      );

      Logger.info(
        'Session logged: Score=$engagementScore, Duration=${durationSeconds}s, Pages=$pagesRead',
      );
      _resetSession();
    } catch (e) {
      Logger.error('Failed to save session log: $e');
      _setError('Failed to save progress. $e');
    }
  }

  /// Reset session state
  void _resetSession() {
    _currentStory = null;
    _currentPageIndex = 0;
    _isPlaying = false;
    _audioProgress = 0.0;
    _startTime = 0;
    _clearError();
    _clearProgressMessage();
    _audioPlayer.stop();
    notifyListeners();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  // Private helper methods
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void _setProgressMessage(String? message) {
    _progressMessage = message;
    notifyListeners();
  }

  void _clearProgressMessage() {
    _progressMessage = null;
    notifyListeners();
  }
}
