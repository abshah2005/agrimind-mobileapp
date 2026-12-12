import 'package:flutter/material.dart';

import '../design/tokens.dart';

/// Segmented control from the design: a `subtle` track with the selected segment raised on
/// `surface`. For small mutually exclusive choices (1H / 24H / 7D, Manual / Auto).
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.semanticLabel,
  });

  final List<(T, String)> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(color: c.subtle, borderRadius: context.shape.controlRadius),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (value, label) in segments)
              Semantics(
                selected: value == selected,
                button: true,
                inMutuallyExclusiveGroup: true,
                excludeSemantics: true,
                label: label,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(value),
                  // 32 dp visual height inside a 44 dp touch row (see minHeight).
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 36, minWidth: 44),
                    child: AnimatedContainer(
                      duration: context.motion.micro,
                      curve: context.motion.inPlace,
                      alignment: Alignment.center,
                      padding: EdgeInsets.symmetric(horizontal: context.space.s3),
                      decoration: BoxDecoration(
                        color: value == selected ? c.surface : Colors.transparent,
                        borderRadius: BorderRadius.circular(context.shape.radiusSm),
                        boxShadow: value == selected ? context.elevation.e1 : const [],
                      ),
                      child: Text(
                        label,
                        style:
                            context.type.buttonSm.copyWith(color: value == selected ? c.textPrimary : c.textSecondary),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
