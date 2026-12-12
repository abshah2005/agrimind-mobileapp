import 'package:flutter/material.dart';

import '../design/tokens.dart';

enum AppButtonVariant { primary, secondary, ghost, danger }

enum AppButtonSize {
  /// 40 dp: actions inside a card.
  small,

  /// 48 dp: default.
  regular,

  /// 52 dp: the one main action on a screen (Sign in).
  large,
}

/// The app's button. A variant is a parameter, never a copy. While [loading] it shows a
/// spinner, ignores taps (no double submit) and keeps its width.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.regular,
    this.icon,
    this.loading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = context.shape;
    final height = switch (size) {
      AppButtonSize.small => shape.controlHeightSm,
      AppButtonSize.regular => shape.controlHeight,
      AppButtonSize.large => shape.controlHeightLg,
    };
    final textStyle = size == AppButtonSize.small ? context.type.buttonSm : context.type.button;
    final padding = EdgeInsets.symmetric(horizontal: size == AppButtonSize.small ? context.space.s3 : context.space.s4);
    final foreground = switch (variant) {
      AppButtonVariant.primary => c.textInverse,
      AppButtonVariant.danger => c.onDanger,
      AppButtonVariant.secondary => c.textPrimary,
      AppButtonVariant.ghost => c.brandText,
    };

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox.square(
            dimension: shape.iconSm,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        else if (icon != null)
          Icon(icon, size: shape.iconMd - 2),
        if (loading || icon != null) SizedBox(width: context.space.s2),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis, maxLines: 1)),
      ],
    );

    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(shape.minTapTarget, height)),
      padding: WidgetStatePropertyAll(padding),
      textStyle: WidgetStatePropertyAll(textStyle),
      // Height below 48 dp is visual only: the tap target stays 48.
      tapTargetSize: MaterialTapTargetSize.padded,
    );
    // While loading, keep the enabled colours (a no-op callback) and swallow taps below.
    final callback = loading && onPressed != null ? () {} : onPressed;

    final Widget button = switch (variant) {
      AppButtonVariant.primary => FilledButton(onPressed: callback, style: style, child: content),
      AppButtonVariant.danger => FilledButton(
          onPressed: callback,
          style: style.copyWith(
            backgroundColor: WidgetStateProperty.resolveWith((s) {
              if (s.contains(WidgetState.disabled)) return c.muted;
              if (s.contains(WidgetState.pressed)) return c.dangerSolidHover;
              return c.danger.solid;
            }),
            foregroundColor: WidgetStatePropertyAll(c.onDanger),
          ),
          child: content,
        ),
      AppButtonVariant.secondary => OutlinedButton(onPressed: callback, style: style, child: content),
      AppButtonVariant.ghost => TextButton(onPressed: callback, style: style, child: content),
    };

    final shown = IgnorePointer(ignoring: loading, child: button);
    return expand ? SizedBox(width: double.infinity, child: shown) : shown;
  }
}
