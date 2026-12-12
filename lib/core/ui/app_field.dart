import 'package:flutter/material.dart';

import '../design/tokens.dart';
import 'app_icons.dart';

/// Text input with its label above (design: label 13/18 medium, 48 dp field, icon inside).
class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.label,
    this.controller,
    this.icon,
    this.hint,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.autofillHints,
    this.obscureText = false,
    this.suffix,
    this.enabled = true,
    this.autofocus = false,
    this.onChanged,
    this.suffixText,
    this.readOnly = false,
    this.onTap,
    this.helper,
  });

  final String label;
  final TextEditingController? controller;
  final IconData? icon;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final Widget? suffix;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  /// Unit shown inside the field ("acres", "L").
  final String? suffixText;

  /// For fields that open a picker instead of the keyboard (dates).
  final bool readOnly;
  final VoidCallback? onTap;

  /// Hint under the field ("Day 52 of the season").
  final String? helper;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.type.bodySm.copyWith(fontWeight: FontWeight.w500)),
        SizedBox(height: context.space.s1 + 2),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onFieldSubmitted: onSubmitted,
          autofillHints: autofillHints,
          obscureText: obscureText,
          enabled: enabled,
          autofocus: autofocus,
          onChanged: onChanged,
          readOnly: readOnly,
          onTap: onTap,
          autocorrect: false,
          enableSuggestions: !obscureText,
          // 16 sp so Android does not zoom and text stays readable outdoors.
          style: context.type.body.copyWith(fontSize: 16),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: icon == null ? null : Icon(icon, size: context.shape.iconMd),
            suffixIcon: suffix,
            suffixText: suffixText,
            suffixStyle: context.type.body.copyWith(color: context.colors.textTertiary),
            helperText: helper,
            helperStyle: context.type.bodySm.copyWith(color: context.colors.textTertiary),
            // The label is the visible Text above; this keeps it in the accessibility tree
            // as the field's name without drawing a second label.
            semanticCounterText: '',
          ),
        ),
      ],
    );
  }
}

/// Password field with a show/hide toggle.
class AppPasswordField extends StatefulWidget {
  const AppPasswordField({
    super.key,
    required this.label,
    this.controller,
    this.validator,
    this.textInputAction,
    this.onSubmitted,
    this.autofillHints = const [AutofillHints.password],
    this.enabled = true,
  });

  final String label;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String> autofillHints;
  final bool enabled;

  @override
  State<AppPasswordField> createState() => _AppPasswordFieldState();
}

class _AppPasswordFieldState extends State<AppPasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return AppField(
      label: widget.label,
      controller: widget.controller,
      validator: widget.validator,
      icon: AppIcons.lock,
      obscureText: _hidden,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      autofillHints: widget.autofillHints,
      keyboardType: TextInputType.visiblePassword,
      enabled: widget.enabled,
      suffix: IconButton(
        tooltip: _hidden ? 'Show password' : 'Hide password',
        onPressed: () => setState(() => _hidden = !_hidden),
        icon: Icon(_hidden ? AppIcons.eye : AppIcons.eyeOff, size: context.shape.iconMd),
        color: context.colors.textTertiary,
      ),
    );
  }
}

/// Form-level error (e.g. wrong credentials) shown above the submit button.
class FormErrorBanner extends StatelessWidget {
  const FormErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final danger = context.colors.danger;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(context.space.s3),
        decoration: BoxDecoration(
          color: danger.bg,
          borderRadius: context.shape.controlRadius,
          border: Border.all(color: danger.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(AppIcons.error, size: context.shape.iconMd, color: danger.fg),
            SizedBox(width: context.space.s2),
            Expanded(child: Text(message, style: context.type.body.copyWith(color: danger.fg))),
          ],
        ),
      ),
    );
  }
}
