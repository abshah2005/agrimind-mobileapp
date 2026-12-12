import 'package:flutter/material.dart';

import '../design/tokens.dart';

/// Loading placeholders. They pulse gently, and stay still when reduced motion is on.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({super.key, this.width, required this.height, this.radius});

  final double? width;
  final double height;
  final double? radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.prefersReducedMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Color.lerp(c.subtle, c.muted, _controller.value),
          borderRadius: BorderRadius.circular(widget.radius ?? context.shape.radiusMd),
        ),
      ),
    );
  }
}

/// A column of card-shaped skeletons for a loading screen.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 3, this.itemHeight = 120});

  final int count;
  final double itemHeight;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: Column(
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) SizedBox(height: context.space.s3),
              SkeletonBox(height: itemHeight, radius: context.shape.radiusLg),
            ],
          ],
        ),
      );
}
