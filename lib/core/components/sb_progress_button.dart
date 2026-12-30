import 'dart:async';
import 'package:flutter/material.dart';

/// Lifecycle states of an [SbProgressButton]: waiting for input, running
/// the async task, task finished successfully, or task failed.
enum ButtonState {
  /// Waiting for a tap.
  idle,

  /// The async task is running.
  loading,

  /// The task completed successfully.
  success,

  /// The task threw.
  error,
}

/// A submit button that narrates its async task: tapping it shrinks the pill
/// to a circle over 300 ms while [onPressed] runs, then unfolds it into a
/// success (green check) or error (error-color close) state for two seconds
/// before resetting to [idleText].
///
/// Presses while not idle are ignored; success and error colors follow the
/// theme's brightness and error palette. Under reduced motion the shrink and
/// unfold are skipped, landing straight on the states. Non-finite or
/// non-positive [width]/[height] fall back to 200x50. Screen readers hear
/// the state label (idleText/loading/successText/errorText) as a button,
/// live while not idle.
class SbProgressButton extends StatefulWidget {
  /// The async task to run; resolving shows success, throwing shows error.
  final Future<void> Function() onPressed;

  /// Label shown while idle; defaults to "Submit".
  final String idleText;

  /// Label shown after the task succeeds; defaults to "Done!".
  final String successText;

  /// Label shown after the task throws; defaults to "Failed".
  final String errorText;

  /// Width of the pill; defaults to 200.
  final double width;

  /// Height of the pill (and the circle it shrinks to); defaults to 50.
  final double height;

  /// Fill color while idle and during the transition; defaults to blue
  /// accent.
  final Color baseColor;

  const SbProgressButton({
    super.key,
    required this.onPressed,
    this.idleText = 'Submit',
    this.successText = 'Done!',
    this.errorText = 'Failed',
    this.width = 200.0,
    this.height = 50.0,
    this.baseColor = Colors.blueAccent,
  });

  @override
  State<SbProgressButton> createState() => _SbProgressButtonState();
}

class _SbProgressButtonState extends State<SbProgressButton>
    with TickerProviderStateMixin {
  ButtonState _state = ButtonState.idle;
  bool _reduceMotion = false;
  Timer? _resetTimer;

  late AnimationController _widthController;
  late Animation<double> _widthAnimation;

  late AnimationController _colorController;
  late Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();

    // Controls shrinking to a circle
    _widthController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _widthAnimation = Tween<double>(begin: widget.width, end: widget.height)
        .animate(
          CurvedAnimation(
            parent: _widthController,
            curve: Curves.easeInOutCubic,
          ),
        );

    // Controls color transitions for success/error
    _colorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _colorAnimation = ColorTween(
      begin: widget.baseColor,
      end: Colors.green,
    ).animate(_colorController);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(covariant SbProgressButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.width != oldWidget.width || widget.height != oldWidget.height) {
      _widthAnimation = Tween<double>(begin: widget.width, end: widget.height)
          .animate(
            CurvedAnimation(
              parent: _widthController,
              curve: Curves.easeInOutCubic,
            ),
          );
    }
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _widthController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  Future<void> _handlePress() async {
    if (_state != ButtonState.idle) return;

    setState(() {
      _state = ButtonState.loading;
    });

    if (_reduceMotion) {
      // Skip the shrink/unfold choreography and land straight on the
      // loading spinner frame.
      _widthController.value = 1.0;
    } else {
      // Shrink button to circle
      await _widthController.forward();
    }
    if (!mounted) return;

    final colorScheme = Theme.of(context).colorScheme;
    try {
      await widget.onPressed();
      if (!mounted) return;
      // Success! Use the theme's success tone instead of raw Colors.green so
      // the button matches the rest of the semantic palette in both themes.
      _colorAnimation = ColorTween(
        begin: widget.baseColor,
        end: colorScheme.brightness == Brightness.dark
            ? const Color(0xFF10B981)
            : const Color(0xFF059669),
      ).animate(_colorController);
      _colorController.forward();
      setState(() {
        _state = ButtonState.success;
      });
    } catch (e) {
      if (!mounted) return;
      // Error! Same reasoning: a fixed red ignores the dark palette.
      _colorAnimation = ColorTween(
        begin: widget.baseColor,
        end: colorScheme.error,
      ).animate(_colorController);
      _colorController.forward();
      setState(() {
        _state = ButtonState.error;
      });
    }

    if (!_reduceMotion) {
      // Expand back to full width
      await _widthController.reverse();
      if (!mounted) return;
    } else {
      _widthController.value = 0.0;
    }

    // Wait for user to read the message, then reset. A cancellable timer
    // (rather than Future.delayed) keeps the read-delay from outliving the
    // button when it is disposed mid-flow.
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      _colorController.reverse();
      setState(() {
        _state = ButtonState.idle;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    // A negative/NaN height asserted inside the SizedBox and the radius.
    final double height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 50.0;
    final label = switch (_state) {
      ButtonState.idle => widget.idleText,
      ButtonState.loading => 'Loading',
      ButtonState.success => widget.successText,
      ButtonState.error => widget.errorText,
    };
    return Semantics(
      button: true,
      enabled: _state == ButtonState.idle,
      liveRegion: _state != ButtonState.idle,
      label: label,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: Listenable.merge([_widthController, _colorController]),
        builder: (context, child) {
          return GestureDetector(
            onTap: _handlePress,
            child: Container(
              width: _widthAnimation.value,
              height: height,
              decoration: BoxDecoration(
                color: _colorAnimation.value,
                borderRadius: BorderRadius.circular(height / 2),
                boxShadow: [
                  BoxShadow(
                    color: (_colorAnimation.value ?? Colors.black).withValues(
                      alpha: 0.3,
                    ),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(child: _buildContent()),
            ),
          );
        },
      ),
    );
  }

  Widget _buildContent() {
    if (_state == ButtonState.loading && _widthController.isCompleted) {
      // Show spinner when fully shrunk
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
      );
    }

    // Only show text when fully expanded (or mostly expanded)
    if (_widthController.value < 0.2) {
      String text = widget.idleText;
      IconData? icon;

      if (_state == ButtonState.success) {
        text = widget.successText;
        icon = Icons.check;
      } else if (_state == ButtonState.error) {
        text = widget.errorText;
        icon = Icons.close;
      }

      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.fade,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      );
    }

    return const SizedBox.shrink(); // Empty during transition
  }
}
