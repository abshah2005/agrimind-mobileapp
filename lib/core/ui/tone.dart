import 'package:flutter/widgets.dart';

import '../design/app_colors.dart';
import '../design/tokens.dart';

/// Severity of a status, alert or badge. Maps to a StatusColors family.
enum Tone { neutral, success, warning, danger, info }

extension ToneColors on Tone {
  StatusColors colorsOf(BuildContext context) {
    final c = context.colors;
    return switch (this) {
      Tone.success => c.success,
      Tone.warning => c.warning,
      Tone.danger => c.danger,
      Tone.info => c.info,
      Tone.neutral => StatusColors(fg: c.textSecondary, bg: c.subtle, border: c.borderDefault, solid: c.textTertiary),
    };
  }
}
