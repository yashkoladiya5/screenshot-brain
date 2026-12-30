import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A pill button that bursts particles on press: tapping it fires
/// [onPressed] and launches [particleCount] dots of [particleColor] from
/// the button's centre outward over 600 ms with an ease-out-cubic curve,
/// shrinking and fading as they travel, while the button itself does a
/// 10% bump-scale.
///
/// Re-pressing while a burst is running is ignored. Under reduced motion the
/// burst and bump are skipped but [onPressed] still fires exactly once, so
/// callers never lose the event. Non-finite or non-positive [width]/[height]
/// fall back to 200x60; the box reserves 150 px of slack so particles never
/// clip. Screen readers see a button.
class SbParticleExplosionButton extends StatefulWidget {
  /// The button label/content shown on the pill.
  final Widget child;

  /// Invoked on tap, once per press.
  final VoidCallback onPressed;

  /// Color of the particles and the pill fill; defaults to pink.
  final Color particleColor;

  /// Number of particles per burst; defaults to 30.
  final int particleCount;

  /// Width of the pill; defaults to 200.
  final double width;

  /// Height of the pill; defaults to 60.
  final double height;

  const SbParticleExplosionButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.particleColor = const Color(0xFFFF4081),
    this.particleCount = 30,
    this.width = 200.0,
    this.height = 60.0,
  });

  @override
  State<SbParticleExplosionButton> createState() =>
      _SbParticleExplosionButtonState();
}

class _SbParticleExplosionButtonState extends State<SbParticleExplosionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final math.Random _random = math.Random();
  final List<_Particle> _particles = [];
  bool _isExploding = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _controller.addListener(() {
      setState(() {});
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _isExploding = false;
        });
        _controller.reset();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _triggerExplosion() {
    if (_isExploding) return;

    if (_reduceMotion) {
      // No burst and no press scale; fire the action once.
      widget.onPressed();
      return;
    }

    // Generate random particles
    _particles.clear();
    for (int i = 0; i < widget.particleCount; i++) {
      // Random angle (0 to 2pi)
      final double angle = _random.nextDouble() * 2 * math.pi;

      // Random velocity/distance multiplier
      final double velocity = 50.0 + _random.nextDouble() * 100.0;

      // Random size
      final double size = 3.0 + _random.nextDouble() * 6.0;

      _particles.add(_Particle(angle: angle, velocity: velocity, size: size));
    }

    setState(() {
      _isExploding = true;
    });

    _controller.forward(from: 0.0);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    // A negative/NaN size asserted inside the padded SizedBox.
    final double width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 200.0;
    final double height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 60.0;
    return SizedBox(
      width: width + 150, // Add padding for particles to explode into
      height: height + 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The particles
          if (_isExploding)
            CustomPaint(
              size: Size(width + 150, height + 150),
              painter: _ParticlePainter(
                particles: _particles,
                progress: Curves.easeOutCubic.transform(_controller.value),
                color: widget.particleColor,
              ),
            ),

          // The button itself
          Semantics(
            button: true,
            onTap: _triggerExplosion,
            child: GestureDetector(
              onTap: _triggerExplosion,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  // Button scales down slightly when tapped, then bounces back
                  final double scale = _controller.isAnimating
                      ? 1.0 - (math.sin(_controller.value * math.pi) * 0.1)
                      : 1.0;

                  return Transform.scale(
                    scale: scale,
                    child: Container(
                      width: width,
                      height: height,
                      decoration: BoxDecoration(
                        color: widget.particleColor,
                        borderRadius: BorderRadius.circular(30.0),
                        boxShadow: [
                          BoxShadow(
                            color: widget.particleColor.withValues(alpha: 0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: widget.child,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Particle {
  final double angle;
  final double velocity;
  final double size;

  _Particle({required this.angle, required this.velocity, required this.size});
}

class _ParticlePainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;
  final Color color;

  _ParticlePainter({
    required this.particles,
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);

    for (final particle in particles) {
      // Calculate current position based on velocity and progress
      final double distance = particle.velocity * progress;
      final double dx = center.dx + math.cos(particle.angle) * distance;
      final double dy = center.dy + math.sin(particle.angle) * distance;

      // Calculate current opacity (fade out as they expand)
      final double opacity = (1.0 - progress).clamp(0.0, 1.0);

      // Calculate current size (shrink as they fade)
      final double currentSize = particle.size * opacity;

      if (currentSize > 0) {
        final Paint paint = Paint()
          ..color = color.withValues(alpha: opacity)
          ..style = PaintingStyle.fill;

        canvas.drawCircle(Offset(dx, dy), currentSize, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.particles != particles;
  }
}
