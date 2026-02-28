import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/story_model.dart';
import '../models/story_page.dart';
import '../models/preferences.dart';
import '../repositories/story_repository.dart';
import '../services/logger_service.dart';
import '../services/word_timing_service.dart';

class StoryViewModel extends ChangeNotifier {
  final StoryRepository _repository;
  late final AudioPlayer _audioPlayer;

  StoryModel? _currentStory;
  int _currentPageIndex = 0;
  bool _isLoading = false;
  String? _errorMessage;
  String? _snackbarMessage; // Transient snackbar message that auto-pops screen
  String? _progressMessage; // Progress indicator for story generation phases
  bool _isPlaying = false;
  double _audioProgress = 0.0;
  int _startTime = 0; // For session duration tracking
  int? _highlightedWordIndex; // Index of currently highlighted word
  bool _autoAdvanceEnabled =
      true; // Auto-advance to next page on audio completion
  bool _isAutoAdvancing = false; // Guard against multiple auto-advance triggers
  Function(int pageIndex)? _onPageChangeRequested; // Callback for PageView sync

  // Getters
  StoryModel? get currentStory => _currentStory;
  int get currentPageIndex => _currentPageIndex;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get snackbarMessage => _snackbarMessage;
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

  /// Register callback for PageView synchronization during auto-advance
  void setPageChangeCallback(Function(int pageIndex) callback) {
    _onPageChangeRequested = callback;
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
        Logger.info('Audio playback completed');
        Logger.info(
          'Auto-advance status: enabled=$_autoAdvanceEnabled, inProgress=$_isAutoAdvancing, hasNext=$hasNextPage, currentPage=${_currentPageIndex + 1}, totalPages=$totalPages',
        );
        if (_autoAdvanceEnabled && !_isAutoAdvancing && hasNextPage) {
          _autoAdvanceToNextPage();
        } else {
          pauseAudio();
        }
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
        throw Exception('Story not found in repository');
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
        throw Exception('Story generation failed');
      }

      // Phase 3: Finalizing (happens in repository)
      _setProgressMessage('Finalizing your story...');

      // Cache the story
      await _repository.cacheStory(parentUid, childId, story);
      Logger.info('Story generated and cached: ${story.title}');

      _currentStory = story;
      _currentPageIndex = 0;
      _clearProgressMessage();
    } catch (e) {
      Logger.error('Exception while generating story: $e');
      final errorMsg = e.toString();

      // Check if this is a narrative generation failure
      if (errorMsg.contains('Narrative generation failed')) {
        // Transient snackbar that auto-pops the screen
        _snackbarMessage = 'Story generation failed. Please try again.';
        notifyListeners();
      } else {
        // Show persistent error screen with retry option
        _setError('Unable to generate story. Please try again.');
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
      _autoAdvanceEnabled = true; // Re-enable auto-advance when resuming
      _clearError();
      notifyListeners();

      Logger.info('Loading audio from: ${page.audioUrl}');
      await _audioPlayer.setUrl(page.audioUrl!);
      
      // Log audio player state before playing
      Logger.info('Audio player volume: ${_audioPlayer.volume}');
      Logger.info('Audio player duration: ${_audioPlayer.duration}');
      Logger.info('Audio player playback rate: ${_audioPlayer.speed}');
      
      await _audioPlayer.play();
      
      Logger.info('Audio playback started - auto-advance enabled');
      Logger.info('Current player state: ${_audioPlayer.playerState}');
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
      _autoAdvanceEnabled = false; // Disable auto-advance when user pauses
      _highlightedWordIndex = null; // Reset highlighting when pausing
      notifyListeners();

      await _audioPlayer.pause();
      Logger.info('Audio playback paused - auto-advance disabled');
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

  /// Auto-advance to next page with audio, or stop if no next page exists
  Future<void> _autoAdvanceToNextPage() async {
    if (_isAutoAdvancing) {
      Logger.warning(
        'Auto-advance already in progress, ignoring duplicate trigger',
      );
      return;
    }

    Logger.info('Starting auto-advance from page ${_currentPageIndex + 1}');
    _isAutoAdvancing = true;

    try {
      int nextPageIndex = _currentPageIndex + 1;

      // Skip pages without audio URLs
      while (nextPageIndex < totalPages &&
          (_currentStory?.pages[nextPageIndex].audioUrl == null ||
              _currentStory!.pages[nextPageIndex].audioUrl!.isEmpty)) {
        Logger.info(
          'Skipping page ${nextPageIndex + 1} (no audio), looking for next...',
        );
        nextPageIndex++;
      }

      // If we found a page with audio, advance to it
      if (nextPageIndex < totalPages) {
        Logger.info(
          'Auto-advancing to page ${nextPageIndex + 1} (audio available)',
        );
        _currentPageIndex = nextPageIndex;
        _highlightedWordIndex = null;
        _onPageChangeRequested?.call(nextPageIndex);
        notifyListeners();

        // Play audio on new page
        Logger.info('Playing audio on new page ${nextPageIndex + 1}');
        await playAudio();
      } else {
        // No more pages with audio, stop playback
        Logger.info(
          'No more pages with audio available - stopping auto-advance',
        );
        await pauseAudio();
      }
    } catch (e) {
      Logger.error('Auto-advance failed: $e');
      _isAutoAdvancing = false;
      _setError('Failed to advance to next page: $e');
    } finally {
      _isAutoAdvancing = false;
    }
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

  void clearSnackbarMessage() {
    _snackbarMessage = null;
    notifyListeners();
  }
}
