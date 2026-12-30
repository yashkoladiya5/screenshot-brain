import 'package:flutter/material.dart';

/// A kinetic scrollbar: a right-edge indicator pinned to [scrollController]
/// whose height grows from [minHeight] toward [maxHeight] the faster the
/// list scrolls while its width squishes by up to 40% and its glow
/// intensifies, tracking scroll progress top-to-bottom.
///
/// Scroll velocity is measured per event, smoothed with a 0.7/0.3 blend, and
/// when scrolling stops an elastic 500 ms spring relaxes the stretch back to
/// the resting bar. Under reduced motion the stretch stays at zero, leaving
/// a calm fixed-size indicator. A [maxHeight] below [minHeight] is raised to
/// [minHeight], and non-finite or non-positive geometry renders as zero.
class SbKineticScrollIndicator extends StatefulWidget {
  /// The scrollable list's controller; re-attached when swapped.
  final ScrollController scrollController;

  /// Color of the indicator and its glow; defaults to vivid orange.
  final Color color;

  /// Resting width of the indicator; defaults to 6.
  final double width;

  /// Height of the resting indicator; defaults to 40.
  final double minHeight;

  /// Height at maximum stretch; defaults to 120 and never drops below
  /// [minHeight].
  final double maxHeight;

  const SbKineticScrollIndicator({
    super.key,
    required this.scrollController,
    this.color = const Color(0xFFFF3D00),
    this.width = 6.0,
    this.minHeight = 40.0,
    this.maxHeight = 120.0,
  });

  @override
  State<SbKineticScrollIndicator> createState() =>
      _SbKineticScrollIndicatorState();
}

class _SbKineticScrollIndicatorState extends State<SbKineticScrollIndicator>
    with SingleTickerProviderStateMixin {
  bool _reduceMotion = false;
  double _scrollProgress = 0.0;
  double _velocity = 0.0;

  // To calculate velocity manually since ScrollController's velocity isn't always reliable
  double _lastScrollOffset = 0.0;
  DateTime _lastScrollTime = DateTime.now();

  late AnimationController _springController;
  late Animation<double> _springAnimation;
  ScrollController? _attachedController;
  bool _notifierAttached = false;

  void _attachController() {
    final controller = widget.scrollController;
    if (identical(controller, _attachedController)) return;
    _detachController();
    _attachedController = controller;
    controller.addListener(_onScroll);
  }

  void _detachController() {
    final controller = _attachedController;
    if (controller == null) return;
    controller.removeListener(_onScroll);
    if (_notifierAttached && controller.hasClients) {
      controller.position.isScrollingNotifier.removeListener(
        _onScrollStateChanged,
      );
    }
    _notifierAttached = false;
    _attachedController = null;
  }

  void _ensureScrollingNotifier() {
    final controller = widget.scrollController;
    if (!mounted || !controller.hasClients || _notifierAttached) return;
    controller.position.isScrollingNotifier.addListener(_onScrollStateChanged);
    _notifierAttached = true;
  }

  @override
  void initState() {
    super.initState();
    _attachController();

    // The spring controller snaps the stretched indicator back to its normal shape
    _springController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _springAnimation = Tween<double>(begin: 0.0, end: 0.0).animate(
      CurvedAnimation(parent: _springController, curve: Curves.elasticOut),
    );

    _springAnimation.addListener(() {
      // If we aren't actively scrolling, we use the spring's value to bounce back to 0 velocity
      if (!widget.scrollController.position.isScrollingNotifier.value) {
        setState(() {
          _velocity = _springAnimation.value;
        });
      }
    });

    // The notifier only exists once the controller is attached; attaching it
    // in initState threw when the indicator was built before its list.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _ensureScrollingNotifier(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(covariant SbKineticScrollIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.scrollController, widget.scrollController)) {
      _detachController();
      _attachController();
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _ensureScrollingNotifier(),
      );
    }
  }

  @override
  void dispose() {
    _detachController();
    _springController.dispose();
    super.dispose();
  }

  void _onScrollStateChanged() {
    if (!widget.scrollController.position.isScrollingNotifier.value) {
      // Scrolling just stopped! We take the current velocity and animate it back to 0 with a spring
      _springAnimation = Tween<double>(begin: _velocity, end: 0.0).animate(
        CurvedAnimation(parent: _springController, curve: Curves.elasticOut),
      );
      _springController.forward(from: 0.0);
    }
  }

  void _onScroll() {
    if (!widget.scrollController.hasClients) return;

    final position = widget.scrollController.position;
    final maxScroll = position.maxScrollExtent;

    if (maxScroll <= 0) return;

    // Calculate basic progress (0.0 to 1.0)
    final progress = (position.pixels / maxScroll).clamp(0.0, 1.0);

    // Manually calculate instantaneous velocity
    final now = DateTime.now();
    final dt = now.difference(_lastScrollTime).inMilliseconds.toDouble();

    double currentVelocity = 0.0;
    if (dt > 0) {
      final dx = position.pixels - _lastScrollOffset;
      // pixels per millisecond
      currentVelocity = dx / dt;
    }

    // Smooth out the velocity reading slightly so it doesn't flicker wildly
    _velocity = (_velocity * 0.7) + (currentVelocity * 0.3);

    _lastScrollOffset = position.pixels;
    _lastScrollTime = now;

    setState(() {
      _scrollProgress = progress;
    });
  }

  @override
  Widget build(BuildContext context) {
    _ensureScrollingNotifier();
    final minHeight = widget.minHeight.isFinite && widget.minHeight > 0 ? widget.minHeight : 0.0;
    final maxHeight = widget.maxHeight < minHeight
        ? minHeight
        : widget.maxHeight;
    final width = widget.width.isFinite && widget.width > 0 ? widget.width : 0.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final double trackHeight = constraints.maxHeight;

        // Base physics math
        // Absolute velocity determines how much it stretches
        final double absVelocity = _velocity.abs();

        // Stretch factor: 0.0 (no stretch) to 1.0 (max stretch). Reduced
        // motion keeps the indicator a calm fixed-size bar.
        final double stretch = _reduceMotion
            ? 0.0
            : (absVelocity / 5.0).clamp(0.0, 1.0);

        // Dynamic height: grows as you scroll faster
        final double currentHeight =
            minHeight + ((maxHeight - minHeight) * stretch);

        // Dynamic width: shrinks (squishes) as it stretches taller, maintaining mass
        final double currentWidth = width * (1.0 - (stretch * 0.4));

        // Calculate the top position based on scroll progress
        // We need to account for the indicator's height so it doesn't bleed off the bottom
        final double topPosition =
            _scrollProgress * (trackHeight - currentHeight);

        // But wait! If we are actively stretching, we need to shift the anchor point.
        // If scrolling DOWN (positive velocity), it should stretch from the TOP (anchor top).
        // If scrolling UP (negative velocity), it should stretch from the BOTTOM (anchor bottom).
        // This makes it look like it's dragging behind the scroll point.

        double yOffset = 0.0;
        if (_velocity > 0) {
          // Stretching down. Top position remains the same, but the added height goes downward.
          yOffset = 0.0;
        } else if (_velocity < 0) {
          // Stretching up. We must shift the top position UP by the amount it grew.
          final double heightDiff = currentHeight - minHeight;
          yOffset = -heightDiff;
        }

        return Container(
          width: width + 4, // Hitbox padding
          height: trackHeight,
          alignment: Alignment.topRight, // Always pin to the right edge
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: topPosition + yOffset,
                right: 2,
                child: Container(
                  width: currentWidth,
                  height: currentHeight,
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(currentWidth / 2),
                    boxShadow: [
                      BoxShadow(
                        color: widget.color.withValues(alpha: 0.4),
                        blurRadius:
                            8 * stretch, // Glows harder when moving faster
                        spreadRadius: 1 * stretch,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
