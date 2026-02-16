import 'dart:math';
import 'package:flutter/material.dart';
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

  @override
  void initState() {
    super.initState();
    _loadGame();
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
    _pageController.dispose();
    super.dispose();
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
      appBar: AppBar(
        title: const Text('Vocabulary Game'),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
      ),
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
          if (viewModel.currentWordIndex >= viewModel.totalWords) {
            // Save metrics and navigate
            WidgetsBinding.instance.addPostFrameCallback((_) {
              viewModel
                  .finishGame(
                    widget.childId,
                    widget.sessionId,
                    'story_id_placeholder',
                  )
                  .then((_) {
                    Navigator.pop(context);
                  });
            });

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
                  const SizedBox(height: 24.0),

                  // Main game area
                  Expanded(child: _buildGameArea(viewModel, currentWord!)),
                ],
              ),

              // Success overlay
              if (viewModel.showDefinition)
                VocabSuccessWidget(
                  word: currentWord!,
                  onNext: () {
                    // Auto-advance handled by ViewModel
                  },
                  onPlayAudio: () {
                    // TODO: Integrate TTS service
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Audio pronunciation coming soon!'),
                      ),
                    );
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

    return Column(
      children: [
        // Word puzzle (hint)
        WordPuzzleWidget(
          wordLength: currentWord.word.length,
          hint: currentWord.definition,
        ),
        const SizedBox(height: 32.0),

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
        const SizedBox(height: 32.0),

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
        const Spacer(),

        // Available letters pool
        Container(
          padding: const EdgeInsets.all(16.0),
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
                  fontSize: 14.0,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12.0),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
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
      ],
    );
  }
}
