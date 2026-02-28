import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../view_models/storybook_view_model.dart';
import '../widgets/story_page_widget.dart';
import '../services/firestore_service.dart';
import '../services/logger_service.dart';

class StorybookScreen extends StatefulWidget {
  final String parentUid;
  final String childId;
  final String sessionId;
  final bool autoGenerateIfMissing;

  const StorybookScreen({
    Key? key,
    required this.parentUid,
    required this.childId,
    required this.sessionId,
    this.autoGenerateIfMissing = false,
  }) : super(key: key);

  @override
  State<StorybookScreen> createState() => _StorybookScreenState();
}

class _StorybookScreenState extends State<StorybookScreen> {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    // Lock to landscape orientation
    _setLandscapeOrientation();

    // Load story on first build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStory();
    });
  }

  /// Lock the device to landscape orientation (left and right).
  void _setLandscapeOrientation() {
    try {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      Logger.info('✓ Landscape orientation locked + immersive UI enabled');
    } catch (e) {
      Logger.error('Failed to lock landscape orientation: $e');
    }
  }

  void _loadStory() {
    final viewModel = context.read<StoryViewModel>();

    // Register PageView sync callback for auto-advance
    viewModel.setPageChangeCallback((pageIndex) {
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          pageIndex,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });

    viewModel.loadStory(widget.parentUid, widget.childId, widget.sessionId);
  }

  @override
  void dispose() {
    // Restore portrait orientation when leaving storybook
    _restorePortraitOrientation();
    _pageController.dispose();
    super.dispose();
  }

  /// Restore the device to portrait orientation.
  void _restorePortraitOrientation() {
    try {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      Logger.info('✓ Portrait orientation restored + system UI restored');
    } catch (e) {
      Logger.error('Failed to restore portrait orientation: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Save session when leaving
        final viewModel = context.read<StoryViewModel>();
        if (viewModel.currentStory != null) {
          await viewModel.finishStory(widget.childId);
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        extendBodyBehindAppBar: true,
        body: Consumer<StoryViewModel>(
          builder: (context, viewModel, _) {
            // Handle narrative generation failure with snackbar + auto-pop
            if (viewModel.snackbarMessage != null) {
              Future.microtask(() {
                if (context.mounted) {
                  final message = viewModel.snackbarMessage;
                  // Clear message immediately to prevent duplicate snackbars
                  viewModel.clearSnackbarMessage();

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(message!),
                      backgroundColor: Colors.red[400],
                      duration: const Duration(seconds: 2),
                    ),
                  );
                  // Auto-pop after snackbar duration
                  Future.delayed(const Duration(seconds: 2), () {
                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                  });
                }
              });
            }

            if (viewModel.isLoading) {
              return _LoadingScreen(progressMessage: viewModel.progressMessage);
            }

            if (viewModel.errorMessage != null) {
              return _ErrorScreen(
                message: viewModel.errorMessage!,
                onRetry: _loadStory,
                isFallback:
                    viewModel.currentStory?.metadata?['fallback'] ?? false,
              );
            }

            if (viewModel.currentStory == null ||
                viewModel.currentStory!.isEmpty) {
              return const _EmptyScreen();
            }

            return _StoryContent(
              viewModel: viewModel,
              pageController: _pageController,
              childId: widget.childId,
              parentUid: widget.parentUid,
              sessionId: widget.sessionId,
            );
          },
        ),
      ),
    );
  }

  // Unused method kept for future implementation
  // void _showExitDialog(BuildContext context) {
  //   showDialog(
  //     context: context,
  //     builder: (context) => AlertDialog(
  //       title: const Text('Exit Story?'),
  //       content: const Text('Your progress will be saved.'),
  //       actions: [
  //         TextButton(
  //           onPressed: () => Navigator.pop(context),
  //           child: const Text('Continue Reading'),
  //         ),
  //         TextButton(
  //           onPressed: () {
  //             final viewModel = context.read<StoryViewModel>();
  //             viewModel.finishStory(widget.childId);
  //             Navigator.pop(context);
  //             Navigator.pop(context); // Exit screen
  //           },
  //           child: const Text('Exit'),
  //         ),
  //       ],
  //     ),
  //   );
  // }
}

/// Main story content widget
class _StoryContent extends StatelessWidget {
  final StoryViewModel viewModel;
  final PageController pageController;
  final String childId;
  final String parentUid;
  final String sessionId;

  const _StoryContent({
    required this.viewModel,
    required this.pageController,
    required this.childId,
    required this.parentUid,
    required this.sessionId,
  });

  /// Handles finish-story flow: save session, then navigate to vocab game or pop.
  Future<void> _handleFinishStory(BuildContext context) async {
    final story = viewModel.currentStory;
    await viewModel.finishStory(childId);

    if (!context.mounted) return;

    final hasVocab =
        story != null &&
        story.outline != null &&
        story.outline!.vocabularyWords.isNotEmpty;

    final pageImages =
        story?.pages
            .where((p) => p.imageUrl != null && p.imageUrl!.isNotEmpty)
            .length ??
        0;
    final pageAudio =
        story?.pages
            .where((p) => p.audioUrl != null && p.audioUrl!.isNotEmpty)
            .length ??
        0;

    Logger.info('Story completion check:');
    Logger.info(
      '  - Vocabulary: $hasVocab (${story?.outline?.vocabularyWords.length ?? 0} words)',
    );
    Logger.info('  - Images: $pageImages/${story?.pages.length ?? 0} pages');
    Logger.info('  - Audio: $pageAudio/${story?.pages.length ?? 0} pages');

    if (hasVocab) {
      Logger.info('✓ Proceeding to vocabulary game');
      final navigator = Navigator.of(context);
      try {
        final firestoreService = context.read<FirestoreService>();
        final childProfile = await firestoreService.getChildProfile(
          parentUid,
          childId,
        );
        final difficulty = childProfile?.vocabGameDifficulty ?? 2;
        final vocabRoute =
            '/vocabulary_game?'
            'parentUid=$parentUid&'
            'childId=$childId&'
            'sessionId=$sessionId&'
            'difficulty=$difficulty';
        navigator.pushNamed(vocabRoute);
        Logger.info('Navigator.pushNamed called');
      } catch (e) {
        Logger.error('Error during navigation: $e');
      }
    } else {
      Logger.warning('No vocabulary data - vocabulary game unavailable');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Story complete! Return to home to continue.'),
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Full-screen swipeable story pages
        Positioned.fill(
          child: PageView.builder(
            controller: pageController,
            onPageChanged: viewModel.goToPage,
            itemCount: viewModel.totalPages,
            itemBuilder: (context, index) => Consumer<StoryViewModel>(
              builder: (context, vm, _) => StoryPageWidget(
                page: viewModel.currentStory!.pages[index],
                isActive: index == viewModel.currentPageIndex,
                highlightedWordIndex: index == viewModel.currentPageIndex
                    ? vm.highlightedWordIndex
                    : null,
                isLastPage: index == viewModel.totalPages - 1,
                onFinish: () => _handleFinishStory(context),
              ),
            ),
          ),
        ),

        // Semi-transparent back button (top-left)
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          left: 8,
          child: Material(
            color: Colors.black38,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.maybePop(context),
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ),

        // Audio play/pause button (top-right) with highlighting
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          right: 8,
          child: Consumer<StoryViewModel>(
            builder: (context, vm, _) {
              final hasAudio =
                  vm.currentPage?.audioUrl != null &&
                  vm.currentPage!.audioUrl!.isNotEmpty;
              
              Logger.info(
                'Audio button check - Page ${vm.currentPageIndex}: '
                'audioUrl=${vm.currentPage?.audioUrl ?? "NULL"}, '
                'hasAudio=$hasAudio',
              );
              
              if (!hasAudio) return const SizedBox.shrink();
              return Material(
                color: Colors.black45,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: vm.isPlaying ? vm.pauseAudio : vm.playAudio,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: AnimatedIcon(
                      icon: AnimatedIcons.play_pause,
                      progress: AlwaysStoppedAnimation(
                        vm.isPlaying ? 1.0 : 0.0,
                      ),
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Page dot indicators (bottom-centre)
        Positioned(
          bottom: 12,
          left: 0,
          right: 0,
          child: PageIndicator(
            currentPage: viewModel.currentPageIndex,
            totalPages: viewModel.totalPages,
            activeColor: Colors.white,
            inactiveColor: Colors.white38,
          ),
        ),
      ],
    );
  }
}

/// Loading screen widget
class _LoadingScreen extends StatelessWidget {
  final String? progressMessage;

  const _LoadingScreen({this.progressMessage});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated progress indicator
          const SizedBox(
            width: 60,
            height: 60,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation(Colors.deepPurple),
            ),
          ),
          const SizedBox(height: 24),
          // Main title
          Text(
            'Creating your story...',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.deepPurple,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          // Phase-specific progress message
          if (progressMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Text(
                    progressMessage!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.deepPurple[300],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          // Subtitle/help text
          Text(
            progressMessage != null
                ? 'This typically takes 50-60 seconds'
                : 'This may take a moment',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          // Animated dots to show activity
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: Colors.grey[100],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                '${_getPhaseEmoji(progressMessage)} Processing...',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey[700]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Get emoji indicator for current phase
  String _getPhaseEmoji(String? message) {
    if (message == null) return '⏳';
    if (message.contains('structure'))
      return '📋'; // Phase 1: Creating structure
    if (message.contains('content')) return '✨'; // Phase 2: Generating content
    if (message.contains('backup')) return '💾'; // Fallback: Using backup
    if (message.contains('emergency'))
      return '🆘'; // Emergency: Using emergency
    return '⏳';
  }
}

/// Error screen widget
class _ErrorScreen extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final bool isFallback;

  const _ErrorScreen({
    required this.message,
    required this.onRetry,
    this.isFallback = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isFallback ? Icons.info_outline : Icons.error_outline,
              size: 64,
              color: isFallback ? Colors.orange[400] : Colors.red[400],
            ),
            const SizedBox(height: 24),
            Text(
              isFallback ? 'Story Loading Issue' : 'Oops! Something went wrong',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: isFallback ? Colors.orange[400] : Colors.red[400],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              isFallback
                  ? 'We\'re showing a story from our library while we fetch your personalized one.'
                  : message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            if (!isFallback)
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Empty screen widget
class _EmptyScreen extends StatelessWidget {
  const _EmptyScreen();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.book_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 24),
          Text(
            'No story available',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 12),
          Text(
            'Check back later for new stories!',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }
}
