import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/tokens.dart';
import '../../../core/format/fmt.dart';
import '../../../core/ui/ui.dart';
import '../../fields/fields.dart';
import '../application/fertilizer_providers.dart';
import '../models/fertilizer_plan.dart';
import 'widgets/nutrients_card.dart';
import 'widgets/schedule_card.dart';

/// The Fertilizer tab of the Pump screen (design: M-Fert).
class FertilizerView extends ConsumerWidget {
  const FertilizerView({super.key, required this.field});

  final Field field;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(fertilizerPlanProvider(field));
    return AsyncStateSwitcher(
      stateKey: switch (plan) {
        AsyncValue(hasValue: true) => 'data',
        AsyncError() => 'error',
        _ => 'loading',
      },
      child: switch (plan) {
        AsyncValue(:final FertilizerPlan value) => _Plan(field: field, plan: value),
        AsyncError(:final error) =>
          ErrorState(error: error, onRetry: () => ref.invalidate(fertilizerPlanProvider(field))),
        _ => const SkeletonList(count: 3, itemHeight: 140),
      },
    );
  }
}

class _Plan extends StatelessWidget {
  const _Plan({required this.field, required this.plan});

  final Field field;
  final FertilizerPlan plan;

  @override
  Widget build(BuildContext context) {
    final next = plan.next;
    final allDone = next == null && plan.stages.isNotEmpty && plan.stages.every((s) => s.status == StageStatus.past);
    final quota = plan.quota;
    final acres = '${Fmt.decimal(field.areaAcre)} ${field.areaAcre == 1 ? 'acre' : 'acres'}';

    return CardStack(
      children: [
        NutrientsCard(
          n: plan.nitrogenPerAcre,
          p: plan.phosphorusPerAcre,
          k: plan.potassiumPerAcre,
          context_: '${field.cropName}, day ${field.cropDay}, $acres',
        ),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: 'Next dose',
                value: next == null ? 'None' : next.name,
                footnote: switch (next) {
                  null when allDone => 'All doses done',
                  null => 'Nothing planned',
                  FertilizerStage(status: StageStatus.due) => 'Due now · ${Fmt.decimal(next.totalKg, places: 0)} kg',
                  _ =>
                    'In ${next.daysLeft} ${next.daysLeft == 1 ? 'day' : 'days'} · ${Fmt.decimal(next.totalKg, places: 0)} kg',
                },
                valueTone: next?.status == StageStatus.due ? Tone.warning : null,
              ),
            ),
            SizedBox(width: context.space.s3),
            Expanded(
              child: StatTile(
                label: 'Quota left',
                value: quota?.available ?? false ? Fmt.grouped(quota!.remainingKg!) : '–',
                unit: quota?.available ?? false ? ' kg' : null,
                footnote: quota == null
                    ? 'No quota account'
                    : quota.available
                        ? (quota.nextStageWithinQuota == false ? 'Not enough for the next dose' : 'On chain')
                        : 'Ledger unavailable',
                statusTone: Tone.warning,
              ),
            ),
          ],
        ),
        ScheduleCard(
          stages: plan.stages,
          sownOn: field.sownOn,
          seasonTotalKg: plan.seasonTotalKg,
          overQuota: quota?.seasonWithinQuota == false,
        ),
        Text(
          plan.source.isEmpty ? 'Guideline amounts. Confirm with your local agriculture officer.' : plan.source,
          style: context.type.caption.copyWith(color: context.colors.textTertiary),
        ),
      ],
    );
  }
}
