import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A floating music player card: a spinning record avatar (the
/// [imageUrl], falling back to a music-note placeholder on load error),
/// the track [title] and [artist], previous/play-pause/next controls and a
/// thin bottom [progress] bar (0.0-1.0, asserted; NaN renders as 0).
///
/// The disc rotates once every 10 s while playing and freezes under reduced
/// motion. Tapping play/pause toggles the internal state — animated over
/// 200 ms, instantly under reduced motion — and invokes
/// [onPlayPauseToggle]; changing [initialPlayingState] re-syncs the state.
/// The card is announced to screen readers as "title by artist, playing/
/// paused".
class SbFloatingMusicPlayer extends StatefulWidget {
  /// Track title shown in bold, clamped to one line.
  final String title;

  /// Artist name shown under the title, clamped to one line.
  final String artist;

  /// URL of the album art shown in the rotating disc.
  final String imageUrl;

  /// Whether the player starts in the playing state; defaults to false.
  final bool initialPlayingState;

  /// Called after the play/pause button toggles the internal state.
  final VoidCallback onPlayPauseToggle;

  /// Called when the next-track button is tapped.
  final VoidCallback onNext;

  /// Called when the previous-track button is tapped.
  final VoidCallback onPrevious;

  /// Playback progress from 0.0 to 1.0 driving the bottom bar.
  final double progress;

  const SbFloatingMusicPlayer({
    super.key,
    required this.title,
    required this.artist,
    required this.imageUrl,
    required this.onPlayPauseToggle,
    required this.onNext,
    required this.onPrevious,
    this.initialPlayingState = false,
    this.progress = 0.0,
  }) : assert(progress >= 0.0 && progress <= 1.0);

  @override
  State<SbFloatingMusicPlayer> createState() => _SbFloatingMusicPlayerState();
}

class _SbFloatingMusicPlayerState extends State<SbFloatingMusicPlayer>
    with SingleTickerProviderStateMixin {
  late bool _isPlaying;
  late AnimationController _spinController;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _isPlaying = widget.initialPlayingState;
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Playback controls still work; only the spinning record disc is free of
      // continuous motion for users who asked for it.
      _spinController
        ..stop()
        ..value = 0.5;
    } else if (_isPlaying && !_spinController.isAnimating) {
      _spinController.repeat();
    }
  }

  @override
  void didUpdateWidget(SbFloatingMusicPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPlayingState != oldWidget.initialPlayingState) {
      setState(() {
        _isPlaying = widget.initialPlayingState;
        if (_isPlaying && !_reduceMotion) {
          _spinController.repeat();
        } else {
          _spinController.stop();
        }
      });
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  void _handlePlayPause() {
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying && !_reduceMotion) {
        _spinController.repeat();
      } else {
        _spinController.stop();
      }
    });
    widget.onPlayPauseToggle();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progress = widget.progress.isFinite
        ? widget.progress.clamp(0.0, 1.0)
        : 0.0;
    final motion = _reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Semantics(
      container: true,
      label:
          '${widget.title} by ${widget.artist}, '
          '${_isPlaying ? 'playing' : 'paused'}',
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: SBSpacing.md,
          vertical: SBSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(SBRadius.xl),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(SBRadius.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Section
              Padding(
                padding: const EdgeInsets.all(SBSpacing.md),
                child: Row(
                  children: [
                    // Spinning Record Avatar
                    RotationTransition(
                      turns: _spinController,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.network(
                            widget.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                                  color: colorScheme.surfaceContainerHighest,
                                  child: const Icon(Icons.music_note_rounded),
                                ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: SBSpacing.md),
                    // Track Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textScaler: MediaQuery.textScalerOf(
                              context,
                            ).clamp(maxScaleFactor: 1.2),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.artist,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textScaler: MediaQuery.textScalerOf(
                              context,
                            ).clamp(maxScaleFactor: 1.2),
                          ),
                        ],
                      ),
                    ),
                    // Controls
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Previous track',
                          icon: const Icon(Icons.skip_previous_rounded),
                          color: colorScheme.onSurface,
                          onPressed: widget.onPrevious,
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: AnimatedSwitcher(
                              duration: motion,
                              transitionBuilder: (child, anim) =>
                                  ScaleTransition(scale: anim, child: child),
                              child: Icon(
                                _isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                key: ValueKey(_isPlaying),
                              ),
                            ),
                            color: colorScheme.primary,
                            tooltip: _isPlaying ? 'Pause' : 'Play',
                            onPressed: _handlePlayPause,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next track',
                          icon: const Icon(Icons.skip_next_rounded),
                          color: colorScheme.onSurface,
                          onPressed: widget.onNext,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Bottom Progress Bar
              Stack(
                children: [
                  Container(
                    height: 4,
                    width: double.infinity,
                    color: colorScheme.surfaceContainerHighest,
                  ),
                  AnimatedContainer(
                    duration: motion,
                    height: 4,
                    width: MediaQuery.sizeOf(context).width * progress,
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(4),
                        bottomRight: Radius.circular(4),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
