import 'package:flutter/material.dart';

import '../design/tokens.dart';
import 'tone.dart';

/// A small coloured dot. Colour is never the only signal: always pair it with text.
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.tone, this.small = false});

  final Tone tone;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final size = small ? context.shape.statusDotSm : context.shape.statusDot;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: tone.colorsOf(context).solid, shape: BoxShape.circle),
      ),
    );
  }
}

/// Text in the tone's foreground colour, optionally with a leading dot ("● Sell within 2 days").
class StatusText extends StatelessWidget {
  const StatusText({super.key, required this.label, required this.tone, this.dot = false});

  final String label;
  final Tone tone;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: context.type.label.copyWith(color: tone.colorsOf(context).fg),
    );
    if (!dot) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [StatusDot(tone: tone, small: true), SizedBox(width: context.space.s1 + 2), text],
    );
  }
}

/// Pill badge with tone fill ("Connected", "Low").
class AppBadge extends StatelessWidget {
  const AppBadge({super.key, required this.label, this.tone = Tone.neutral, this.dot = false});

  final String label;
  final Tone tone;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final colors = tone.colorsOf(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: context.space.s2, vertical: context.space.s1 / 2),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(context.shape.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[StatusDot(tone: tone, small: true), SizedBox(width: context.space.s1)],
          Text(label, style: context.type.label.copyWith(color: colors.fg)),
        ],
      ),
    );
  }
}

/// Thin progress bar (quota use). [value] 0..1, clamped.
class ThinProgressBar extends StatelessWidget {
  const ThinProgressBar({super.key, required this.value, this.color, this.semanticLabel});

  final double value;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return Semantics(
      label: semanticLabel,
      value: '${(v * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(context.shape.radiusXs),
        child: LinearProgressIndicator(
          value: v,
          minHeight: 6,
          color: color ?? context.colors.chart1,
          backgroundColor: context.colors.subtle,
        ),
      ),
    );
  }
}
