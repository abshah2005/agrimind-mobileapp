import 'package:flutter/material.dart';

import '../design/tokens.dart';
import 'app_icons.dart';
import 'pressable.dart';

/// Outlined card: surface fill, 1 px borderDefault, radius 12, no shadow (elevation comes
/// from borders in this design system).
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding, this.onTap, this.semanticLabel});

  final Widget child;

  /// Defaults to 16 dp. Pass EdgeInsets.zero for cards made of full-width rows.
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    // Material (not a decorated Container) so ListTiles and ink inside paint on the card.
    final body = Material(
      color: context.colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: context.shape.cardRadius,
        side: BorderSide(color: context.colors.borderDefault),
      ),
      child: Padding(
        padding: padding ?? EdgeInsets.all(context.space.s4),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
    if (onTap == null) return body;
    return Pressable(onTap: onTap, semanticLabel: semanticLabel, child: body);
  }
}

/// Card heading row: title (+ optional subtitle) on the left, an optional link on the right.
class CardHeader extends StatelessWidget {
  const CardHeader({super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.type.cardTitle),
              if (subtitle != null) ...[
                SizedBox(height: context.space.s1 / 2),
                Text(subtitle!, style: context.type.bodySm.copyWith(color: context.colors.textTertiary)),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// "Details >" style link used in card headers.
class TextAction extends StatelessWidget {
  const TextAction({super.key, required this.label, required this.onTap, this.icon = AppIcons.chevronRight});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.textSecondary;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: context.shape.controlRadius,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: context.shape.minTapTarget - 8, minWidth: context.shape.minTapTarget),
          child: Padding(
            padding: EdgeInsets.only(left: context.space.s2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: context.type.bodySm.copyWith(color: color, fontWeight: FontWeight.w500)),
                if (icon != null) Icon(icon, size: context.shape.iconSm, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
