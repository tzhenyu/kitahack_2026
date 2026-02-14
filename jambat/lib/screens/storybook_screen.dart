import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/storybook_view_model.dart';
import '../widgets/story_page_widget.dart';
import '../widgets/audio_player_widget.dart';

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

    // Load story on first build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStory();
    });
  }

  void _loadStory() {
    final viewModel = context.read<StoryViewModel>();
    viewModel.loadStory(widget.parentUid, widget.childId, widget.sessionId);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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
        appBar: AppBar(
          title: Consumer<StoryViewModel>(
            builder: (context, viewModel, child) {
              return Text(
                viewModel.currentStory?.title ?? 'Loading Story...',
                overflow: TextOverflow.ellipsis,
              );
            },
          ),
          elevation: 0,
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
          actions: [
            // Settings/Exit button
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: IconButton(
                  icon: const Icon(Icons.exit_to_app),
                  onPressed: () => _showExitDialog(context),
                ),
              ),
            ),
          ],
        ),
        body: Consumer<StoryViewModel>(
          builder: (context, viewModel, _) {
            if (viewModel.isLoading) {
              return const _LoadingScreen();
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
            );
          },
        ),
      ),
    );
  }

  void _showExitDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit Story?'),
        content: const Text('Your progress will be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue Reading'),
          ),
          TextButton(
            onPressed: () {
              final viewModel = context.read<StoryViewModel>();
              viewModel.finishStory(widget.childId);
              Navigator.pop(context);
              Navigator.pop(context); // Exit screen
            },
            child: const Text('Exit'),
          ),
        ],
      ),
    );
  }
}

/// Main story content widget
class _StoryContent extends StatelessWidget {
  final StoryViewModel viewModel;
  final PageController pageController;
  final String childId;

  const _StoryContent({
    required this.viewModel,
    required this.pageController,
    required this.childId,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Progress bar
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: ReadingProgress(
            progress: viewModel.readingProgress,
            currentPage: viewModel.currentPageIndex,
            totalPages: viewModel.totalPages,
          ),
        ),
        // Story content
        Expanded(
          child: PageView.builder(
            controller: pageController,
            onPageChanged: (index) {
              viewModel.goToPage(index);
            },
            itemCount: viewModel.totalPages,
            itemBuilder: (context, index) => StoryPageWidget(
              page: viewModel.currentStory!.pages[index],
              isActive: index == viewModel.currentPageIndex,
            ),
          ),
        ),
        // Audio player
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: AudioPlayerWidget(
            audioUrl: viewModel.currentPage?.audioUrl,
            isPlaying: viewModel.isPlaying,
            progress: viewModel.audioProgress,
            onPlayPressed: viewModel.playAudio,
            onPausePressed: viewModel.pauseAudio,
            onProgressChanged: viewModel.updateAudioProgress,
          ),
        ),
        // Navigation buttons
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Previous button
              ElevatedButton.icon(
                onPressed: viewModel.hasPreviousPage
                    ? () {
                        viewModel.previousPage();
                        pageController.previousPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Previous'),
              ),
              // Page indicators
              PageIndicator(
                currentPage: viewModel.currentPageIndex,
                totalPages: viewModel.totalPages,
              ),
              // Next button
              ElevatedButton.icon(
                onPressed: viewModel.hasNextPage
                    ? () {
                        viewModel.nextPage();
                        pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Next'),
              ),
            ],
          ),
        ),
        // Finish button (visible on last page)
        if (!viewModel.hasNextPage)
          Padding(
            padding: const EdgeInsets.only(
              bottom: 16.0,
              left: 16.0,
              right: 16.0,
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  await viewModel.finishStory(childId);
                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 12.0),
                ),
                child: const Text(
                  'Finish Story',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Loading screen widget
class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 60,
            height: 60,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation(Colors.deepPurple),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Loading your story...',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'This may take a moment',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
          ),
        ],
      ),
    );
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
