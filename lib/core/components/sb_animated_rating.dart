import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbAnimatedRating extends StatefulWidget {
  final int maxRating;
  final int initialRating;
  final ValueChanged<int>? onRatingChanged;
  final double iconSize;
  final Color activeColor;
  final Color inactiveColor;

  /// When false the stars are display-only and ignore taps.
  final bool readOnly;

  /// Accessibility label; defaults to `N of M stars`.
  final String? semanticLabel;

  const SbAnimatedRating({
    super.key,
    this.maxRating = 5,
    this.initialRating = 0,
    this.onRatingChanged,
    this.iconSize = 40.0,
    this.activeColor = Colors.amber,
    this.inactiveColor = Colors.grey,
    this.readOnly = false,
    this.semanticLabel,
  });

  @override
  State<SbAnimatedRating> createState() => _SbAnimatedRatingState();
}

class _SbAnimatedRatingState extends State<SbAnimatedRating>
    with TickerProviderStateMixin {
  late int _currentRating;
  late List<AnimationController> _controllers;
  late List<Animation<double>> _scaleAnimations;
  late List<Animation<double>> _rotationAnimations;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _currentRating = _clampRating(widget.initialRating, widget.maxRating);
    _buildControllers();
  }

  int _clampRating(int rating, int max) => rating.clamp(0, max <= 0 ? 0 : max);

  void _buildControllers() {
    _controllers = List.generate(
      widget.maxRating <= 0 ? 0 : widget.maxRating,
      (index) => AnimationController(
        vsync: this,
        duration: SBAnimations.slow,
      ),
    );

    _scaleAnimations = _controllers.map((controller) {
      return TweenSequence<double>([
        TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.5), weight: 50),
        TweenSequenceItem(tween: Tween(begin: 1.5, end: 1.0), weight: 50),
      ]).animate(CurvedAnimation(parent: controller, curve: Curves.easeInOut));
    }).toList();

    _rotationAnimations = _controllers.map((controller) {
      return Tween<double>(
        begin: 0.0,
        end: 0.2,
      ).animate(CurvedAnimation(parent: controller, curve: Curves.elasticOut));
    }).toList();

    // Set initial state without animation
    for (int i = 0; i < _controllers.length; i++) {
      if (i < _currentRating) {
        _controllers[i].value = 1.0;
      }
    }
  }

  @override
  void didUpdateWidget(covariant SbAnimatedRating oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.maxRating != oldWidget.maxRating) {
      for (final controller in _controllers) {
        controller.dispose();
      }
      _currentRating = _clampRating(_currentRating, widget.maxRating);
      _buildControllers();
    } else if (widget.initialRating != oldWidget.initialRating) {
      _currentRating = _clampRating(widget.initialRating, widget.maxRating);
      for (var i = 0; i < _controllers.length; i++) {
        _controllers[i].value = i < _currentRating ? 1.0 : 0.0;
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onStarTapped(int index) {
    if (widget.readOnly) return;
    int newRating = index + 1;
    if (_currentRating == newRating) {
      newRating = 0; // Toggle off if tapping the same rating
    }

    setState(() {
      _currentRating = newRating;
    });

    for (int i = 0; i < widget.maxRating; i++) {
      if (_reduceMotion) {
        // Jump straight to the final filled/empty frame instead of playing
        // the pop-and-rotate sequence.
        _controllers[i].value = i < _currentRating ? 1.0 : 0.0;
      } else if (i < _currentRating) {
        _controllers[i].forward(from: 0.0);
      } else {
        _controllers[i].reverse();
      }
    }

    if (widget.onRatingChanged != null) {
      widget.onRatingChanged!(_currentRating);
    }
  }

  @override
  Widget build(BuildContext context) {
    // A negative/NaN icon size asserted inside the Icon.
    final double iconSize = widget.iconSize.isFinite && widget.iconSize > 0
        ? widget.iconSize.clamp(8.0, 200.0)
        : 40.0;
    final max = widget.maxRating <= 0 ? 0 : widget.maxRating;
    return Semantics(
      label:
          widget.semanticLabel ??
          '${_currentRating.clamp(0, max)} of $max stars',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(max, (index) {
          return Semantics(
            button: !widget.readOnly,
            label: '${index + 1} star${index == 0 ? '' : 's'}',
            child: GestureDetector(
              onTap: () => _onStarTapped(index),
              child: AnimatedBuilder(
                animation: _controllers[index],
                builder: (context, child) {
                  final isFilled = index < _currentRating;
                  return Transform.scale(
                    scale: _scaleAnimations[index].value,
                    child: Transform.rotate(
                      angle: _rotationAnimations[index].value,
                      child: Icon(
                        isFilled
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: isFilled
                            ? widget.activeColor
                            : widget.inactiveColor,
                        size: iconSize,
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        }),
      ),
    );
  }
}
