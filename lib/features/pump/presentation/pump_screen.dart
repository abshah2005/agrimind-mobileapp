import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/tokens.dart';
import '../../../core/ui/ui.dart';
import '../../fertilizer/fertilizer.dart';
import '../../fields/fields.dart';
import '../application/pump_history.dart';
import '../application/pump_providers.dart';
import '../models/pump_status.dart';
import 'pump_flows.dart';
import 'widgets/history_card.dart';
import 'widgets/latest_check_card.dart';
import 'widgets/run_card.dart';
import 'widgets/status_card.dart';
import 'widgets/worker_paused_banner.dart';

/// Pump tab (design: M-Pump and M-Fert): a Pump / Fertilizer tab bar under the field switcher.
/// The Pump view keeps Stop and Start in a sticky bar above the navigation bar.
class PumpScreen extends ConsumerStatefulWidget {
  const PumpScreen({super.key});

  @override
  ConsumerState<PumpScreen> createState() => _PumpScreenState();
}

class _PumpScreenState extends ConsumerState<PumpScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this)..addListener(_onTab);

  void _onTab() {
    if (!_tabs.indexIsChanging) setState(() {});
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _refresh(Field? field) async {
    ref.invalidate(fieldsProvider);
    if (field != null) {
      ref.invalidate(pumpStatusProvider(field.id));
      ref.invalidate(fieldEventsProvider(field.id));
      ref.invalidate(fertilizerPlanProvider(field));
      ref.invalidate(workerStatusProvider);
    }
    await ref.read(fieldsProvider.future).catchError((Object _) => const <Field>[]);
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(selectedFieldProvider);
    final field = selected.value;
    final onPump = _tabs.index == 0;

    return AppScreen(
      title: 'Pump',
      below: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldSwitcher(),
          if (field != null) ...[
            SizedBox(height: context.space.s2),
            TabBar(
              controller: _tabs,
              labelStyle: context.type.bodyStrong,
              unselectedLabelStyle: context.type.body,
              labelColor: context.colors.textPrimary,
              unselectedLabelColor: context.colors.textSecondary,
              indicatorColor: context.colors.brandSolid,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: context.colors.borderDefault,
              tabs: const [Tab(text: 'Pump'), Tab(text: 'Fertilizer')],
            ),
          ],
        ],
      ),
      onRefresh: () => _refresh(field),
      bottom: field != null && onPump ? _ActionBar(field: field) : null,
      body: switch (selected) {
        AsyncValue(hasValue: true, value: final Field f) => onPump ? _PumpView(field: f) : FertilizerView(field: f),
        AsyncValue(hasValue: true) => const EmptyState(
            icon: AppIcons.field,
            title: 'No fields yet',
            message: 'Pump controls appear here once your agriculture office adds a field for you.',
          ),
        AsyncError(:final error) => ErrorState(error: error, onRetry: () => ref.invalidate(fieldsProvider)),
        _ => const SkeletonList(count: 3),
      },
    );
  }
}

class _PumpView extends ConsumerWidget {
  const _PumpView({required this.field});

  final Field field;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(pumpStatusProvider(field.id));
    final events = ref.watch(fieldEventsProvider(field.id));
    final busy = ref.watch(pumpActionsProvider(field.id));
    final workerStopped = ref.watch(workerStatusProvider).value?.running == false;

    return switch (status) {
      AsyncValue(:final PumpStatus value) => CardStack(
          children: [
            if (workerStopped) const WorkerPausedBanner(),
            PumpStatusCard(
              status: value,
              switchingMode: busy == PumpBusy.switchingMode,
              onModeChanged: (m) => changePumpMode(context, ref, field, m),
            ),
            if (value.running) RunCard(status: value),
            if (value.ledgerPending > 0)
              AppCard(
                child: Row(
                  children: [
                    const StatusDot(tone: Tone.warning),
                    SizedBox(width: context.space.s3),
                    Expanded(
                      child: Text(
                        '${value.ledgerPending} finished ${value.ledgerPending == 1 ? 'run is' : 'runs are'} waiting to be '
                        'recorded on the quota ledger. AgriMind keeps retrying.',
                        style: context.type.bodySm,
                      ),
                    ),
                  ],
                ),
              ),
            LatestCheckCard(
              decision: value.lastDecision,
              checking: busy == PumpBusy.checking,
              onCheck: value.running || busy != null
                  ? null
                  : () async {
                      final outcome = await ref.read(pumpActionsProvider(field.id).notifier).checkNow();
                      if (outcome != null && context.mounted) await showPumpOutcome(context, outcome);
                    },
            ),
            switch (events) {
              AsyncValue(:final List<FieldEvent> value) =>
                PumpHistoryCard(rows: [for (final e in value) describeEvent(e)]),
              AsyncError() => const SizedBox.shrink(),
              _ => SkeletonBox(height: 200, radius: context.shape.radiusLg),
            },
          ],
        ),
      AsyncError(:final error) => ErrorState(error: error, onRetry: () => ref.invalidate(pumpStatusProvider(field.id))),
      _ => const SkeletonList(count: 3),
    };
  }
}

class _ActionBar extends ConsumerWidget {
  const _ActionBar({required this.field});

  final Field field;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(pumpStatusProvider(field.id)).value;
    final busy = ref.watch(pumpActionsProvider(field.id));
    final workerStopped = ref.watch(workerStatusProvider).value?.running == false;
    final running = status?.running ?? false;
    final stopping = status?.stopping ?? false;
    final known = status != null;

    return Row(
      children: [
        AppButton(
          label: stopping ? 'Stopping…' : 'Stop',
          icon: AppIcons.stop,
          variant: running && !stopping ? AppButtonVariant.danger : AppButtonVariant.secondary,
          loading: busy == PumpBusy.stopping,
          onPressed:
              running && !stopping && busy == null ? () => confirmAndStopPump(context, ref, field, status!) : null,
        ),
        SizedBox(width: context.space.s2),
        Expanded(
          child: AppButton(
            label: 'Start pump',
            icon: AppIcons.play,
            expand: true,
            loading: busy == PumpBusy.starting,
            // Stop always works; Start waits for the server's background service.
            onPressed: known && !running && !workerStopped && busy == null
                ? () => confirmAndStartPump(context, ref, field)
                : null,
          ),
        ),
      ],
    );
  }
}
