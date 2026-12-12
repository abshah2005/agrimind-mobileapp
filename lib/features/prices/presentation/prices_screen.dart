import 'package:flutter/material.dart';

import '../../../core/ui/ui.dart';

/// Crop prices tab. Placeholder until its phase ships (docs/PHASES.md).
class PricesScreen extends StatelessWidget {
  const PricesScreen({super.key});

  @override
  Widget build(BuildContext context) => const AppScreen(
        title: 'Crop prices',
        body: MessageState(
          icon: AppIcons.prices,
          title: 'Coming soon',
          message: 'Mandi prices, the 7-day forecast and the best day to sell arrive in a later phase.',
        ),
      );
}
