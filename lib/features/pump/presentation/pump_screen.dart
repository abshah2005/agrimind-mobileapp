import 'package:flutter/material.dart';

import '../../../core/ui/ui.dart';

/// Pump tab. Placeholder until its phase ships (docs/PHASES.md).
class PumpScreen extends StatelessWidget {
  const PumpScreen({super.key});

  @override
  Widget build(BuildContext context) => const AppScreen(
        title: 'Pump',
        body: MessageState(
          icon: AppIcons.pump,
          title: 'Coming soon',
          message: 'Pump status, start and stop, and automatic mode arrive in a later phase.',
        ),
      );
}
