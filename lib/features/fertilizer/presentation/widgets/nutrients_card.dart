import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/ui/ui.dart';

/// "Nutrients per acre, kg" with N, P and K side by side (design: M-Fert).
class NutrientsCard extends StatelessWidget {
  const NutrientsCard({super.key, required this.n, required this.p, required this.k, required this.context_});

  final int n;
  final int p;
  final int k;

  /// "Cabbage, day 52, 2.5 acres".
  final String context_;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardHeader(title: 'Nutrients per acre, kg', trailing: AppBadge(label: 'Guideline')),
          SizedBox(height: context.space.s4),
          Row(
            children: [
              Expanded(child: _Nutrient(value: n, label: 'Nitrogen')),
              Expanded(child: _Nutrient(value: p, label: 'Phosphorus')),
              Expanded(child: _Nutrient(value: k, label: 'Potassium')),
            ],
          ),
          SizedBox(height: context.space.s3),
          Text(context_, style: context.type.bodySm.copyWith(color: context.colors.textTertiary)),
        ],
      ),
    );
  }
}

class _Nutrient extends StatelessWidget {
  const _Nutrient({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$label $value kilograms per acre',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$value', style: context.type.statMd),
            Text(label, style: context.type.label.copyWith(color: context.colors.textTertiary)),
          ],
        ),
      );
}
