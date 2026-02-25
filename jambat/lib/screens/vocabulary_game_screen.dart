import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../view_models/vocabulary_game_view_model.dart';
import '../widgets/vocab_game_progress_widget.dart';
import '../widgets/word_puzzle_widget.dart';
import '../widgets/word_trace_widget.dart';
import '../widgets/vocab_multiple_choice_widget.dart';
import '../widgets/vocab_success_widget.dart';
import '../widgets/vocab_failure_widget.dart';

/// Main screen for the vocabulary trace + confirm game.
///
/// Children trace dotted words, then validate understanding via multiple choice.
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
  bool _isFinishing = false;

  @override
  void initState() {
    super.initState();
    _setLandscapeOrientation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadGame();
    });
  }

  void _setLandscapeOrientation() {
    try {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } catch (e) {
      // Silently fail
    }
  }

  void _loadGame() {
    final viewModel = context.read<VocabularyGameViewModel>();
    viewModel.loadVocabularyGame(
      widget.parentUid,
      widget.childId,
      widget.sessionId,
      widget.initialDifficultyLevel,
    );
  }

  @override
  void dispose() {
    _restorePortraitOrientation();
    super.dispose();
  }

  void _restorePortraitOrientation() {
    try {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    } catch (e) {
      // Silently fail
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<VocabularyGameViewModel>(
        builder: (context, viewModel, _) {
          if (viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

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

          if (viewModel.isGameComplete) {
            if (!_isFinishing) {
              _isFinishing = true;
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                try {
                  await viewModel.finishGame(
                    widget.parentUid,
                    widget.childId,
                    widget.sessionId,
                    'story_id_placeholder',
                  );
                  await Future.delayed(const Duration(seconds: 2));
                  if (mounted) {
                    Navigator.of(context)
                      ..pop()
                      ..pop();
                  }
                } catch (e) {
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

          final currentWord = viewModel.currentWord;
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

          return Stack(
            children: [
              Column(
                children: [
                  VocabGameProgressWidget(
                    timeRemainingMs: viewModel.timeRemainingMs,
                    currentWord: viewModel.currentWordIndex + 1,
                    totalWords: viewModel.totalWords,
                    correctAnswers: viewModel.correctAnswers,
                    difficultyLevel: viewModel.currentDifficulty,
                  ),
                  const SizedBox(height: 8.0),
                  Expanded(child: _buildPhaseContent(viewModel, currentWord)),
                ],
              ),
              if (viewModel.currentPhase == GamePhase.success)
                VocabSuccessWidget(
                  word: currentWord,
                  onNext: () {},
                  onPlayAudio: () {
                    viewModel.playWordAudio();
                  },
                ),
              if (viewModel.currentPhase == GamePhase.failure)
                VocabFailureWidget(
                  correctAnswer: currentWord.word,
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

  Widget _buildPhaseContent(VocabularyGameViewModel viewModel, currentWord) {
    switch (viewModel.currentPhase) {
      case GamePhase.tracing:
        return _buildTracingPhase(viewModel, currentWord);
      case GamePhase.multipleChoice:
        return _buildMultipleChoicePhase(viewModel, currentWord);
      default:
        return const Center(child: CircularProgressIndicator());
    }
  }

  Widget _buildTracingPhase(VocabularyGameViewModel viewModel, currentWord) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: WordPuzzleWidget(
              wordLength: currentWord.word.length,
              hint: currentWord.definition,
            ),
          ),
          const SizedBox(height: 32.0),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: WordTraceWidget(
              word: currentWord.word,
              onCoverageChanged: viewModel.updateTracingCoverage,
              fontSize: 80.0,
            ),
          ),
          const SizedBox(height: 16.0),
          Text(
            'Coverage: ${viewModel.tracingCoveragePercentage.toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.bold,
              color: viewModel.tracingCoveragePercentage >= 60.0
                  ? Colors.green
                  : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMultipleChoicePhase(
    VocabularyGameViewModel viewModel,
    currentWord,
  ) {
    return Center(
      child: VocabMultipleChoiceWidget(
        targetWord: currentWord.word,
        options: viewModel.multipleChoiceOptions,
        onAnswerSelected: viewModel.submitTapAnswer,
      ),
    );
  }
}
