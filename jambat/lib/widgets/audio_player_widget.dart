import 'package:flutter/material.dart';

class AudioPlayerWidget extends StatefulWidget {
  final String? audioUrl;
  final bool isPlaying;
  final double progress;
  final Duration totalDuration;
  final VoidCallback? onPlayPressed;
  final VoidCallback? onPausePressed;
  final Function(double)? onProgressChanged;

  const AudioPlayerWidget({
    Key? key,
    this.audioUrl,
    this.isPlaying = false,
    this.progress = 0.0,
    this.totalDuration = const Duration(minutes: 5),
    this.onPlayPressed,
    this.onPausePressed,
    this.onProgressChanged,
  }) : super(key: key);

  @override
  State<AudioPlayerWidget> createState() => _AudioPlayerWidgetState();
}

class _AudioPlayerWidgetState extends State<AudioPlayerWidget> {
  @override
  Widget build(BuildContext context) {
    final hasAudio = widget.audioUrl != null && widget.audioUrl!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: Colors.deepPurple.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Play/Pause Button
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                decoration: BoxDecoration(
                  color: hasAudio ? Colors.deepPurple : Colors.grey,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: Icon(
                    widget.isPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                  ),
                  onPressed: hasAudio
                      ? (widget.isPlaying
                            ? widget.onPausePressed
                            : widget.onPlayPressed)
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              // Audio Info Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasAudio ? 'Story Audio' : 'No audio available',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.isPlaying ? 'Playing...' : 'Tap to listen',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              // Volume Icon
              Icon(
                Icons.volume_up,
                color: hasAudio ? Colors.deepPurple : Colors.grey,
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Progress Slider
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
            ),
            child: Slider(
              value: widget.progress.clamp(0.0, 1.0),
              onChanged: hasAudio
                  ? (value) {
                      widget.onProgressChanged?.call(value);
                    }
                  : null,
              activeColor: Colors.deepPurple,
              inactiveColor: Colors.grey[300],
            ),
          ),
          const SizedBox(height: 8),
          // Time Info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(widget.progress, widget.totalDuration),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                _formatDuration(1.0, widget.totalDuration),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDuration(double progress, Duration total) {
    final current = Duration(
      milliseconds: (total.inMilliseconds * progress).toInt(),
    );
    final minutes = current.inMinutes;
    final seconds = current.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}

/// Simplified audio player for inline use
class InlineAudioPlayer extends StatelessWidget {
  final bool isAvailable;
  final bool isPlaying;
  final VoidCallback? onToggle;

  const InlineAudioPlayer({
    Key? key,
    this.isAvailable = true,
    this.isPlaying = false,
    this.onToggle,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Tooltip(
        message: isAvailable
            ? (isPlaying ? 'Pause audio' : 'Play audio')
            : 'Audio not available',
        child: Ink(
          decoration: BoxDecoration(
            color: isAvailable ? Colors.deepPurple : Colors.grey,
            shape: BoxShape.circle,
          ),
          child: InkWell(
            onTap: isAvailable ? onToggle : null,
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: AnimatedIcon(
                icon: AnimatedIcons.play_pause,
                progress: AlwaysStoppedAnimation(isPlaying ? 1.0 : 0.0),
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
