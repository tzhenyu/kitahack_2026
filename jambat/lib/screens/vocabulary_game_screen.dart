import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../view_models/vocabulary_game_view_model.dart';
import '../widgets/vocab_game_progress_widget.dart';
import '../widgets/word_puzzle_widget.dart';
import '../widgets/drop_zone_widget.dart';
import '../widgets/letter_box_widget.dart';
import '../widgets/vocab_success_widget.dart';
import '../widgets/vocab_failure_widget.dart';

/// Main screen for the vocabulary drag-and-drop game.
///
/// Displays word puzzles using PageView with drag-and-drop letter interaction.
class VocabularyGameScreen extends StatefulWidget {
  final String parentUid;
  final String childId;
  final String sessionId;
  final int initialDifficultyLevel;

  const VocabularyGameScreen({
    super.key,
    required this.parentUid,
    required this.childId,
    required this.sessionId,
    this.initialDifficultyLevel = 2,
  });

  @override
  State<VocabularyGameScreen> createState() => _VocabularyGameScreenState();
}

class _VocabularyGameScreenState extends State<VocabularyGameScreen> {
  final PageController _pageController = PageController();
  List<String> _availableLetters = [];
  bool _isFinishing = false; // Flag to prevent multiple navigation calls

  @override
  void initState() {
    super.initState();

    // Lock to landscape orientation
    _setLandscapeOrientation();

    // Defer loading until after first build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadGame();
    });
  }

  /// Lock the device to landscape orientation (left and right).
  void _setLandscapeOrientation() {
    try {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } catch (e) {
      // Silently fail - orientation may not be settable on all platforms
    }
  }

  void _loadGame() {
    final viewModel = context.read<VocabularyGameViewModel>();

    // Register PageView sync callback
    viewModel.setPageChangeCallback((pageIndex) {
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          pageIndex,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });

    viewModel.loadVocabularyGame(
      widget.parentUid,
      widget.childId,
      widget.sessionId,
      widget.initialDifficultyLevel,
    );
  }

  @override
  void dispose() {
    // Restore portrait orientation when leaving vocabulary game
    _restorePortraitOrientation();
    _pageController.dispose();
    super.dispose();
  }

  /// Restore the device to portrait orientation.
  void _restorePortraitOrientation() {
    try {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    } catch (e) {
      // Silently fail - orientation may not be restorable on all platforms
    }
  }

  /// Generate available letters for current word.
  ///
  /// Includes word letters + 3 random distractor letters.
  List<String> _generateAvailableLetters(String word) {
    final wordLetters = word.toLowerCase().split('');
    final shuffledWordLetters = List<String>.from(wordLetters)..shuffle();

    // Add 3 random distractor letters
    const alphabet = 'abcdefghijklmnopqrstuvwxyz';
    final random = Random();
    final distractors = <String>[];

    while (distractors.length < 3) {
      final letter = alphabet[random.nextInt(alphabet.length)];
      if (!wordLetters.contains(letter) && !distractors.contains(letter)) {
        distractors.add(letter);
      }
    }

    final allLetters = [...shuffledWordLetters, ...distractors]..shuffle();
    return allLetters;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<VocabularyGameViewModel>(
        builder: (context, viewModel, _) {
          // Loading state
          if (viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          // Error state
          if (viewModel.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 80.0, color: Colors.red[300]),
                  const SizedBox(height: 16.0),
                  Text(
                    viewModel.errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18.0),
                  ),
                  const SizedBox(height: 24.0),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            );
          }

          // Game complete state
          if (viewModel.isGameComplete) {
            print('[VOCAB] isGameComplete=true, isFinishing=$_isFinishing');

            // Save metrics and navigate (only once)
            if (!_isFinishing) {
              _isFinishing = true;
              print('[VOCAB] Game complete - starting finish sequence');
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                try {
                  print('[VOCAB] Calling finishGame...');
                  await viewModel.finishGame(
                    widget.parentUid,
                    widget.childId,
                    widget.sessionId,
                    'story_id_placeholder',
                  );
                  print('[VOCAB] finishGame completed, waiting 2 seconds...');
                  // Wait 2 seconds to show achievement screen
                  await Future.delayed(const Duration(seconds: 2));
                  print('[VOCAB] Popping screens...');
                  if (mounted) {
                    // Pop vocabulary game screen, then storybook screen
                    Navigator.of(context)
                      ..pop()
                      ..pop();
                    print('[VOCAB] Navigation complete');
                  } else {
                    print('[VOCAB] Context not mounted, cannot navigate');
                  }
                } catch (e) {
                  print('[VOCAB] Error finishing game: $e');
                  if (mounted) {
                    Navigator.pop(context);
                  }
                }
              });
            }

            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.emoji_events,
                    size: 100.0,
                    color: Colors.amber[600],
                  ),
                  const SizedBox(height: 24.0),
                  const Text(
                    'Great job!',
                    style: TextStyle(
                      fontSize: 32.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16.0),
                  Text(
                    'You got ${viewModel.correctAnswers} out of ${viewModel.totalWords} words correct!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18.0),
                  ),
                  const SizedBox(height: 24.0),
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16.0),
                  const Text('Saving your progress...'),
                ],
              ),
            );
          }

          // Update available letters when word changes
          final currentWord = viewModel.currentWord;
          if (currentWord != null &&
              (_availableLetters.isEmpty ||
                  !_availableLetters.contains(currentWord.word[0]))) {
            _availableLetters = _generateAvailableLetters(currentWord.word);
          }

          // Handle null currentWord (shouldn't happen after loading, but defensive)
          if (currentWord == null) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16.0),
                  Text('Loading word...'),
                ],
              ),
            );
          }

          // Game active state
          return Stack(
            children: [
              Column(
                children: [
                  // Progress header
                  VocabGameProgressWidget(
                    timeRemainingMs: viewModel.timeRemainingMs,
                    currentWord: viewModel.currentWordIndex + 1,
                    totalWords: viewModel.totalWords,
                    correctAnswers: viewModel.correctAnswers,
                    difficultyLevel: viewModel.currentDifficulty,
                  ),
                  const SizedBox(height: 8.0),

                  // Main game area
                  Expanded(child: _buildGameArea(viewModel, currentWord)),
                ],
              ),

              // Success overlay
              if (viewModel.showDefinition)
                VocabSuccessWidget(
                  word: currentWord,
                  onNext: () {
                    // Auto-advance handled by ViewModel
                  },
                  onPlayAudio: () {
                    viewModel.playWordAudio();
                  },
                ),

              // Failure overlay
              if (viewModel.showFailure)
                VocabFailureWidget(
                  correctAnswer: viewModel.correctAnswer ?? '',
                  canRetry: viewModel.canRetry,
                  onRetry: () => viewModel.requestRetry(),
                  onSkip: () => viewModel.skipWord(),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGameArea(VocabularyGameViewModel viewModel, currentWord) {
    // Get letters not yet dropped
    final availableLettersNotDropped = List<String>.from(_availableLetters);
    for (final letter in viewModel.droppedLetters) {
      availableLettersNotDropped.remove(letter);
    }

    // Debug logging
    print(
      'Building game area for word: ${currentWord.word} (${currentWord.word.length} letters)',
    );

    return Column(
      children: [
        // Word puzzle (hint)
        WordPuzzleWidget(
          wordLength: currentWord.word.length,
          hint: currentWord.definition,
        ),
        const SizedBox(height: 12.0),

        // Drop zone
        DropZoneWidget(
          targetWordLength: currentWord.word.length,
          droppedLetters: viewModel.droppedLetters,
          onLetterDropped: (letter, position) {
            // Remove from available pool
            _availableLetters.remove(letter);
            viewModel.addLetter(letter, position);
            setState(() {});
          },
          onLetterRemoved: (position) {
            // Return to available pool
            final letter = viewModel.droppedLetters[position];
            _availableLetters.add(letter);
            viewModel.removeLetter(position);
            setState(() {});
          },
        ),
        const SizedBox(height: 12.0),

        // Submit button
        if (viewModel.droppedLetters.length == currentWord.word.length)
          ElevatedButton.icon(
            onPressed: () => viewModel.submitAnswer(),
            icon: const Icon(Icons.check_circle),
            label: const Text('Check Answer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 32.0,
                vertical: 16.0,
              ),
              textStyle: const TextStyle(fontSize: 18.0),
            ),
          ),
        const SizedBox(height: 8.0),

        // Available letters pool
        LimitedBox(
          maxHeight: 120.0,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              border: Border(
                top: BorderSide(color: Colors.grey[300]!, width: 2.0),
              ),
            ),
            child: Column(
              children: [
                Text(
                  'Drag letters here:',
                  style: TextStyle(
                    fontSize: 12.0,
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8.0),
                Wrap(
                  spacing: 4.0,
                  runSpacing: 4.0,
                  alignment: WrapAlignment.center,
                  children: availableLettersNotDropped.map((letter) {
                    return LetterBoxWidget(
                      letter: letter,
                      onDragCompleted: () {
                        // Letter was successfully dropped
                        setState(() {});
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
