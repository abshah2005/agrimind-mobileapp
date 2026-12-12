import 'package:flutter/material.dart';

import '../../../core/ui/ui.dart';

/// Irrigation tab. Placeholder until its phase ships (docs/PHASES.md).
class IrrigationScreen extends StatelessWidget {
  const IrrigationScreen({super.key});

  @override
  Widget build(BuildContext context) => const AppScreen(
        title: 'Irrigation',
        body: MessageState(
          icon: AppIcons.irrigation,
          title: 'Coming soon',
          message: 'Advice for your field, soil moisture, rain and the what-if planner arrive in the next phase.',
        ),
      );
}
