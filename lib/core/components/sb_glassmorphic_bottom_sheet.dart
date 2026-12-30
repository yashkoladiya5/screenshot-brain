import 'package:flutter/material.dart';
import 'dart:ui' as ui;

/// A frosted-glass bottom sheet: a top-rounded sheet of [height] with a
/// backdrop blurred by [blurSigma], a [backgroundColor] tint and a 1.5 px
/// [borderColor] edge, plus a decorative drag handle above the scrollable
/// [child].
///
/// Use [show] to present it in a transparent, scroll-controlled modal bottom
/// sheet with zero elevation (required for the backdrop blur to show the
/// content behind). A non-finite or non-positive [height] renders as zero
/// and a non-positive [blurSigma] disables the blur layer.
class SbGlassmorphicBottomSheet extends StatelessWidget {
  /// The sheet content, expanded under the drag handle.
  final Widget child;

  /// Height of the sheet; defaults to 400.
  final double height;

  /// Fill tint over the blur; defaults to 20% white.
  final Color backgroundColor;

  /// Backdrop blur strength in sigma; defaults to 15.
  final double blurSigma;

  /// Color of the top, left and right edges; defaults to 40% white.
  final Color borderColor;

  const SbGlassmorphicBottomSheet({
    super.key,
    required this.child,
    this.height = 400.0,
    this.backgroundColor = const Color(0x33FFFFFF), // Transparent white
    this.blurSigma = 15.0,
    this.borderColor = const Color(0x66FFFFFF),
  });

  /// A static helper method to easily show this bottom sheet
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    double height = 400.0,
    Color backgroundColor = const Color(0x33FFFFFF),
    double blurSigma = 15.0,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor:
          Colors.transparent, // Must be transparent for blur to work
      isScrollControlled: true,
      elevation: 0,
      builder: (context) {
        return SbGlassmorphicBottomSheet(
          height: height,
          backgroundColor: backgroundColor,
          blurSigma: blurSigma,
          child: child,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final safeHeight = height.isFinite && height > 0 ? height : 0.0;
    final sigma = blurSigma.isFinite && blurSigma > 0 ? blurSigma : 0.0;
    return Container(
      height: safeHeight,
      width: double.infinity,
      decoration: const BoxDecoration(
        // We only round the top corners for a bottom sheet
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30.0),
          topRight: Radius.circular(30.0),
        ),
      ),
      // Clip exactly to the border radius so the blur doesn't bleed out of the corners
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // 1. The Blur Layer
          Positioned.fill(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: Container(color: Colors.transparent),
            ),
          ),

          // 2. The Color & Border Layer
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: backgroundColor,
                border: Border(
                  top: BorderSide(color: borderColor, width: 1.5),
                  left: BorderSide(color: borderColor, width: 1.5),
                  right: BorderSide(color: borderColor, width: 1.5),
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30.0),
                  topRight: Radius.circular(30.0),
                ),
              ),
            ),
          ),

          // 3. The Content Layer
          SafeArea(
            child: Column(
              children: [
                // The drag handle indicator is decorative.
                ExcludeSemantics(
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 12.0, bottom: 24.0),
                      width: 40.0,
                      height: 5.0,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                    ),
                  ),
                ),

                // The actual provided content
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
