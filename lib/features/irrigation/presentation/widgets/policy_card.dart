import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/ui/ui.dart';
import '../../models/policy_result.dart';

/// "Policy comparison" (design: M-Irrigation): water, stress days and waste over one simulated
/// season for each policy, against the fixed schedule.
class PolicyCard extends StatelessWidget {
  const PolicyCard({super.key, required this.results, required this.methodInUse});

  final List<PolicyResult> results;
  final String methodInUse;

  @override
  Widget build(BuildContext context) {
    final fixed = results.where((r) => r.kind == PolicyKind.fixed).firstOrNull;
    final ordered = [...results.where((r) => r.kind != PolicyKind.fixed), if (fixed != null) fixed];
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding:
                EdgeInsets.fromLTRB(context.space.s4, context.space.s3 + 2, context.space.s4, context.space.s1 + 2),
            child: CardHeader(
              title: 'Policy comparison',
              subtitle: fixed == null ? 'One simulated season' : 'One simulated season vs the fixed schedule',
            ),
          ),
          for (final r in ordered) _PolicyRow(result: r, inUse: r.isInUse(methodInUse)),
          SizedBox(height: context.space.s2),
        ],
      ),
    );
  }
}

class _PolicyRow extends StatelessWidget {
  const _PolicyRow({required this.result, required this.inUse});

  final PolicyResult result;
  final bool inUse;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final baseline = result.kind == PolicyKind.fixed;
    final stress = Fmt.decimal(result.stressDays);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.space.s4, vertical: context.space.s2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(TextSpan(
                  text: result.displayName,
                  style: baseline ? context.type.body : context.type.bodyStrong,
                  children: [
                    if (inUse) TextSpan(text: ' · in use', style: context.type.body.copyWith(color: c.textTertiary)),
                  ],
                )),
                Text(
                  '${Fmt.decimal(result.waterMm, places: 0)} mm · $stress stress ${result.stressDays == 1 ? 'day' : 'days'} · '
                  '${Fmt.decimal(result.wastedMm, places: 0)} mm wasted',
                  style: context.type.bodySm.copyWith(color: c.textTertiary),
                ),
              ],
            ),
          ),
          SizedBox(width: context.space.s3),
          Text(
            baseline ? 'Baseline' : '${Fmt.decimal(result.savingPct)}% saved',
            style: context.type.bodyStrong.copyWith(
              color: baseline ? c.textTertiary : c.success.fg,
              fontWeight: inUse ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
