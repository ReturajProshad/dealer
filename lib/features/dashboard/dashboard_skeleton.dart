import 'package:material_ui/material_ui.dart';

/// Shimmering placeholder with the same layout as the loaded dashboard.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading dashboard',
      child: Shimmer(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            const _Bone(height: 48, radius: 28),
            const SizedBox(height: 16),
            const _Bone(height: 156, radius: 16),
            const SizedBox(height: 12),
            const Row(
              children: [
                Expanded(child: _Bone(height: 124, radius: 16)),
                SizedBox(width: 12),
                Expanded(child: _Bone(height: 124, radius: 16)),
              ],
            ),
            const SizedBox(height: 28),
            const Align(
              alignment: Alignment.centerLeft,
              child: _Bone(height: 20, width: 130),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < 5; i++)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Bone(height: 16, width: 90),
                          SizedBox(height: 8),
                          _Bone(height: 12, width: 130),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _Bone(height: 16, width: 80),
                        SizedBox(height: 8),
                        _Bone(height: 12, width: 64),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Bone extends StatelessWidget {
  const _Bone({required this.height, this.width, this.radius = 6});

  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    width: width,
    decoration: BoxDecoration(
      // Shimmer repaints this; only the shape matters.
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// Sweeps a highlight across everything [child] paints. Stays still when the
/// device asks for reduced motion.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final base = colors.surfaceContainerHighest;
    final highlight = Color.lerp(base, colors.surface, 0.7)!;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) {
          // Moves from fully off the left edge to fully off the right.
          final x = -3 + 4 * _controller.value;
          return LinearGradient(
            begin: Alignment(x, -0.2),
            end: Alignment(x + 2, 0.2),
            colors: [base, highlight, base],
          ).createShader(bounds);
        },
        child: child,
      ),
    );
  }
}
