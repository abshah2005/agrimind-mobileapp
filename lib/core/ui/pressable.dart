import 'package:flutter/material.dart';

import '../design/tokens.dart';

/// Press-scale feedback for custom tappable surfaces, with a guaranteed 48 dp tap target and
/// proper button semantics (so TalkBack announces it and it is reachable by keyboard).
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.semanticLabel,
    this.borderRadius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final BorderRadius? borderRadius;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap == null || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final motion = context.motion;
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      label: widget.semanticLabel,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: context.shape.minTapTarget, minHeight: context.shape.minTapTarget),
        child: AnimatedScale(
          scale: _down ? motion.pressScale : 1,
          duration: motion.micro,
          curve: motion.inPlace,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: widget.onTap,
              onTapDown: (_) => _set(true),
              onTapUp: (_) => _set(false),
              onTapCancel: () => _set(false),
              borderRadius: widget.borderRadius ?? context.shape.cardRadius,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
