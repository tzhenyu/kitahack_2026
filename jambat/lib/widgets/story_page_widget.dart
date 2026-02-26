import 'package:flutter/material.dart';
import '../models/story_page.dart';

class StoryPageWidget extends StatefulWidget {
  final StoryPage page;
  final bool isActive;
  final Duration transitionDuration;
  final VoidCallback? onPageTransitionComplete;
  final int? highlightedWordIndex;
  final bool isLastPage;
  final VoidCallback? onFinish;

  const StoryPageWidget({
    Key? key,
    required this.page,
    this.isActive = true,
    this.transitionDuration = const Duration(milliseconds: 600),
    this.onPageTransitionComplete,
    this.highlightedWordIndex,
    this.isLastPage = false,
    this.onFinish,
  }) : super(key: key);

  @override
  State<StoryPageWidget> createState() => _StoryPageWidgetState();
}

class _StoryPageWidgetState extends State<StoryPageWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: widget.transitionDuration,
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0.3, 0.0), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );

    if (widget.isActive) {
      _animationController.forward().then((_) {
        widget.onPageTransitionComplete?.call();
      });
    }
  }

  @override
  void didUpdateWidget(StoryPageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive && widget.isActive) {
      _animationController.reset();
      _animationController.forward().then((_) {
        widget.onPageTransitionComplete?.call();
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Full-screen image background
            if (widget.page.imageUrl != null)
              Image.network(
                widget.page.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _buildImageError(),
              )
            else
              _buildImageError(),

            // Gradient overlay for text legibility
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.35, 1.0],
                  colors: [Colors.transparent, Colors.black87],
                ),
              ),
            ),

            // Narrative text — anchored above bottom controls
            Positioned(
              left: 32,
              right: 32,
              bottom: widget.isLastPage ? 76 : 44,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.45,
                ),
                child: SingleChildScrollView(
                  child: _buildHighlightedText(context),
                ),
              ),
            ),

            // Finish Story button (last page only)
            if (widget.isLastPage)
              Positioned(
                bottom: 16,
                left: 64,
                right: 64,
                child: _FinishStoryButton(onFinish: widget.onFinish),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageError() {
    return Container(
      color: Colors.grey[900],
      child: Center(
        child: Icon(
          Icons.image_not_supported,
          color: Colors.grey[600],
          size: 64,
        ),
      ),
    );
  }

  /// Build text with word highlighting based on current audio position
  Widget _buildHighlightedText(BuildContext context) {
    const textShadow = Shadow(
      color: Colors.black87,
      blurRadius: 8,
      offset: Offset(0, 1),
    );

    // If no word timings available, show regular text
    if (widget.page.wordTimings == null || widget.page.wordTimings!.isEmpty) {
      return Text(
        widget.page.text,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontSize: 18,
          height: 1.8,
          color: Colors.white,
          shadows: const [textShadow],
        ),
        textAlign: TextAlign.left,
      );
    }

    // Build highlighted text using RichText and TextSpans
    // NOTE: Use same word splitting logic as WordTimingService for proper alignment
    final words = widget.page.text
        .split(RegExp(r'\s+'))
        .where((word) => word.trim().isNotEmpty)
        .toList();

    final textSpans = <TextSpan>[];
    int cleanWordIndex =
        0; // Index in the cleaned word list (matches timing data)

    for (int i = 0; i < words.length; i++) {
      final displayWord = words[i];
      final cleanWord = displayWord.replaceAll(RegExp(r'[^\w]'), '').trim();

      // Only increment cleanWordIndex if this word contains actual letters/numbers
      final isHighlighted =
          cleanWord.isNotEmpty && widget.highlightedWordIndex == cleanWordIndex;

      const shadow = Shadow(
        color: Colors.black87,
        blurRadius: 8,
        offset: Offset(0, 1),
      );

      textSpans.add(
        TextSpan(
          text: displayWord,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            fontSize: 18,
            height: 1.8,
            color: Colors.white,
            shadows: const [shadow],
            backgroundColor: isHighlighted
                ? Colors.yellow.withValues(alpha: 0.6)
                : null,
            fontWeight: isHighlighted ? FontWeight.bold : null,
          ),
        ),
      );

      // Increment clean word index only for words that have actual content
      if (cleanWord.isNotEmpty) {
        cleanWordIndex++;
      }

      // Add space between words (except for the last word)
      if (i < words.length - 1) {
        textSpans.add(
          TextSpan(
            text: ' ',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontSize: 18,
              height: 1.8,
              color: Colors.white,
              shadows: const [shadow],
            ),
          ),
        );
      }
    }

    return RichText(
      textAlign: TextAlign.left,
      text: TextSpan(children: textSpans),
    );
  }
}

/// Animated "Finish Story" button shown on the last page
class _FinishStoryButton extends StatefulWidget {
  final VoidCallback? onFinish;

  const _FinishStoryButton({this.onFinish});

  @override
  State<_FinishStoryButton> createState() => _FinishStoryButtonState();
}

class _FinishStoryButtonState extends State<_FinishStoryButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    // Delay slightly so it feels like a natural reveal
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: ElevatedButton(
        onPressed: widget.onFinish,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green[600],
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          elevation: 4,
          shadowColor: Colors.black54,
        ),
        child: const Text(
          'Finish Story ✨',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Widget that displays a page indicator with animations
class PageIndicator extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final Color activeColor;
  final Color inactiveColor;

  const PageIndicator({
    Key? key,
    required this.currentPage,
    required this.totalPages,
    this.activeColor = Colors.deepPurple,
    this.inactiveColor = Colors.grey,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        totalPages,
        (index) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: index == currentPage ? 32 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: index == currentPage ? activeColor : inactiveColor,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }
}

/// Widget that displays reading progress
class ReadingProgress extends StatelessWidget {
  final double progress;

  const ReadingProgress({Key? key, required this.progress}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple[400]!),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
