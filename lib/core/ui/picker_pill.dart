import 'package:flutter/material.dart';

import '../design/tokens.dart';
import 'app_icons.dart';

/// The 40 dp outlined pill that opens a picker sheet ("Raiwind Road Cabbage · Day 52 ▾",
/// "Cabbage · Lahore mandi ▾"). Without [onTap] it is a plain label.
class PickerPill extends StatelessWidget {
  const PickerPill({
    super.key,
    required this.label,
    required this.semanticLabel,
    this.detail,
    this.leading,
    this.onTap,
  });

  final String label;
  final String? detail;
  final Widget? leading;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        button: onTap != null,
        label: semanticLabel,
        excludeSemantics: true,
        child: Material(
          color: c.surface,
          shape: RoundedRectangleBorder(
              borderRadius: context.shape.controlRadius, side: BorderSide(color: c.borderStrong)),
          child: InkWell(
            onTap: onTap,
            borderRadius: context.shape.controlRadius,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: context.shape.controlHeightSm),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: context.space.s3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leading != null) ...[leading!, SizedBox(width: context.space.s2)],
                    Flexible(child: Text(label, style: context.type.bodyStrong, overflow: TextOverflow.ellipsis)),
                    if (detail != null) ...[
                      SizedBox(width: context.space.s2),
                      Text(detail!, style: context.type.caption.copyWith(color: c.textTertiary)),
                    ],
                    if (onTap != null) ...[
                      SizedBox(width: context.space.s1),
                      Icon(AppIcons.chevronDown, size: context.shape.iconMd, color: c.textTertiary),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
