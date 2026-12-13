import 'package:flutter/widgets.dart';

import '../loopd_colors.dart';
import '../loopd_motion.dart';
import '../loopd_spacing.dart';

/// A soft light that sweeps across grey shapes while a part of a screen
/// loads (owner, 12 Dec 2026): each card or list shimmers in its own place
/// until its own data is read, then shows it. Never one shimmer for the whole
/// screen.
///
/// The shapes come from [LoopdSkeleton]. With the phone's animations turned
/// off, or in tests, the shapes stay still.
class LoopdShimmer extends StatefulWidget {
  const LoopdShimmer({required this.child, this.label = 'Loading', super.key});

  final Widget child;

  /// Read by screen readers instead of the grey shapes.
  final String label;

  /// Off in tests (`test/flutter_test_config.dart`), so `pumpAndSettle` is
  /// never kept waiting by the sweep.
  static bool animate = true;

  /// One sweep across.
  static const period = Duration(milliseconds: 1300);

  @override
  State<LoopdShimmer> createState() => _LoopdShimmerState();
}

class _LoopdShimmerState extends State<LoopdShimmer> with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(vsync: this, duration: LoopdShimmer.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = !LoopdShimmer.animate || LoopdMotion.of(context).reduced;
    if (still) {
      _sweep.stop();
    } else if (!_sweep.isAnimating) {
      _sweep.repeat();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final base = c.surfaceRaised;
    final light = Color.lerp(base, c.surface, 0.75)!;
    return Semantics(
      label: widget.label,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _sweep,
        builder: (context, child) => ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            // The light starts off the left edge and leaves off the right.
            final x = -1.5 + _sweep.value * 3;
            return LinearGradient(
              begin: Alignment(x - 0.6, -0.3),
              end: Alignment(x + 0.6, 0.3),
              colors: [base, light, base],
              stops: const [0.25, 0.5, 0.75],
            ).createShader(bounds);
          },
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// One grey shape inside a [LoopdShimmer]: a line of text, a button or a
/// whole card.
class LoopdSkeleton extends StatelessWidget {
  const LoopdSkeleton({this.width, this.height = 14, this.radius = 7, super.key});

  /// A line of text, [width] wide.
  const LoopdSkeleton.line({double? width, double height = 12, Key? key})
    : this(width: width, height: height, radius: height / 2, key: key);

  /// A card's outline, [height] tall.
  const LoopdSkeleton.card({required double height, double radius = LoopdRadius.section, Key? key})
    : this(height: height, radius: radius, key: key);

  /// A circle, such as an icon or a picture.
  const LoopdSkeleton.circle({required double size, Key? key})
    : this(width: size, height: size, radius: size / 2, key: key);

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(color: context.colors.surfaceRaised, borderRadius: BorderRadius.circular(radius)),
  );
}

/// A card-shaped placeholder: a rounded box with a few lines in it, in the
/// shape most Loopd cards have (a heading, two lines, a button row).
class LoopdSkeletonCard extends StatelessWidget {
  const LoopdSkeletonCard({this.height = 168, this.label = 'Loading', this.lines = 3, super.key});

  final double height;
  final String label;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Only what fits in [height]: the heading row, then lines, then the
    // button when there is room.
    const padding = 18.0;
    var room = height - padding * 2 - 2 - 40;
    var shown = 0;
    while (shown < lines - 1 && room >= 24) {
      room -= 24;
      shown++;
    }
    final button = room >= 52;
    return LoopdShimmer(
      label: label,
      child: Container(
        height: height,
        padding: const EdgeInsets.all(padding),
        decoration: BoxDecoration(
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(LoopdRadius.section),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                LoopdSkeleton.circle(size: 40),
                SizedBox(width: LoopdSpace.md),
                Expanded(child: LoopdSkeleton.line(height: 14)),
                SizedBox(width: 48),
              ],
            ),
            for (var i = 0; i < shown; i++) ...[
              const SizedBox(height: LoopdSpace.md),
              FractionallySizedBox(widthFactor: i.isEven ? 0.7 : 0.45, child: const LoopdSkeleton.line()),
            ],
            if (button) ...[const Spacer(), const LoopdSkeleton(height: 40, radius: 20)],
          ],
        ),
      ),
    );
  }
}

/// Rows of a list while it loads: a circle and two lines each.
class LoopdSkeletonRows extends StatelessWidget {
  const LoopdSkeletonRows({this.rows = 3, this.label = 'Loading', super.key});

  final int rows;
  final String label;

  @override
  Widget build(BuildContext context) => LoopdShimmer(
    label: label,
    child: Column(
      children: [
        for (var i = 0; i < rows; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                const LoopdSkeleton.circle(size: 40),
                const SizedBox(width: LoopdSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FractionallySizedBox(
                        widthFactor: i.isEven ? 0.6 : 0.75,
                        child: const LoopdSkeleton.line(height: 13),
                      ),
                      const SizedBox(height: LoopdSpace.sm),
                      const FractionallySizedBox(widthFactor: 0.4, child: LoopdSkeleton.line(height: 10)),
                    ],
                  ),
                ),
                const SizedBox(width: LoopdSpace.md),
                const LoopdSkeleton.line(width: 56, height: 13),
              ],
            ),
          ),
      ],
    ),
  );
}

/// A sheet's form while what it needs is read, such as the expense form's
/// accounts and categories: a few labelled fields and the button.
class LoopdSkeletonForm extends StatelessWidget {
  const LoopdSkeletonForm({this.fields = 4, this.label = 'Loading', super.key});

  final int fields;
  final String label;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: LoopdShimmer(
        label: label,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LoopdSkeleton.line(width: 140, height: 40),
            const SizedBox(height: LoopdSpace.xl),
            for (var i = 0; i < fields; i++) ...[
              const LoopdSkeleton.line(width: 90, height: 11),
              const SizedBox(height: LoopdSpace.sm),
              const LoopdSkeleton(height: 52, radius: LoopdRadius.inner),
              const SizedBox(height: LoopdSpace.lg),
            ],
            const SizedBox(height: LoopdSpace.sm),
            const LoopdSkeleton(height: LoopdSize.button, radius: LoopdSize.button / 2),
          ],
        ),
      ),
    ),
  );
}
