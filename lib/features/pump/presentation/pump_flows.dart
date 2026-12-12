import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/tokens.dart';
import '../../../core/format/fmt.dart';
import '../../../core/ui/ui.dart';
import '../../fields/fields.dart';
import '../application/pump_providers.dart';
import '../models/pump_status.dart';

/// The water a start is expected to give, shown in the confirmation.
typedef PumpPlan = ({double waterMm, int litres});

/// Confirm, then ask the backend to start the field's pump, then tell the farmer what it did.
/// Used by the Pump tab and by "Start irrigation" on Home and Irrigation, which pass the
/// current advice as [plan] (the pump feature does not depend on irrigation). Returns true
/// when a run started.
Future<bool> confirmAndStartPump(BuildContext context, WidgetRef ref, Field field, {PumpPlan? plan}) async {
  final status = ref.read(pumpStatusProvider(field.id)).value;
  final decision = status?.lastDecision;
  final p = plan ??
      (decision != null && decision.action == DecisionAction.start
          ? (waterMm: decision.waterMm, litres: decision.litres)
          : null);
  final lpm = status?.litresPerMinute ?? 0;
  final minutes = p == null || lpm <= 0 ? null : Duration(minutes: (p.litres / lpm).round());

  final confirmed = await _confirm(
    context,
    title: 'Start the pump?',
    body: 'AgriMind checks the soil, the weather and your quota first, and may decide not to start.',
    rows: [
      ('Field', field.name),
      if (p != null) ('Water', '${Fmt.decimal(p.waterMm)} mm · ${Fmt.grouped(p.litres)} L'),
      if (minutes != null) ('Time', 'about ${Fmt.duration(minutes)}'),
    ],
    action: 'Start pump',
  );
  if (!confirmed || !context.mounted) return false;
  final outcome = await ref.read(pumpActionsProvider(field.id).notifier).start();
  if (outcome != null && context.mounted) await showPumpOutcome(context, outcome);
  return outcome?.started ?? false;
}

Future<void> confirmAndStopPump(BuildContext context, WidgetRef ref, Field field, PumpStatus status) async {
  final delivered = (status.progress * status.plannedLitres).round();
  final confirmed = await _confirm(
    context,
    title: 'Stop the pump?',
    body: 'The water used so far is recorded on your quota.',
    rows: [('Field', field.name), if (delivered > 0) ('Used so far', 'about ${Fmt.grouped(delivered)} L')],
    action: 'Stop pump',
    danger: true,
    cancel: 'Keep running',
  );
  if (!confirmed || !context.mounted) return;
  final outcome = await ref.read(pumpActionsProvider(field.id).notifier).stop();
  if (outcome != null && context.mounted) await showPumpOutcome(context, outcome);
}

/// Turning automation on is confirmed (the pump will then start by itself); turning it off is not.
Future<void> changePumpMode(BuildContext context, WidgetRef ref, Field field, PumpMode mode) async {
  if (mode == PumpMode.auto) {
    final confirmed = await _confirm(
      context,
      title: 'Turn on automatic mode?',
      body: 'AgriMind will start the pump by itself when the soil is dry, no useful rain is due and your '
          'quota allows. You can stop it or switch back to manual at any time.',
      rows: const [],
      action: 'Turn on',
    );
    if (!confirmed || !context.mounted) return;
  }
  final outcome = await ref.read(pumpActionsProvider(field.id).notifier).setMode(mode);
  if (outcome != null && context.mounted) await showPumpOutcome(context, outcome);
}

/// Good news as a snackbar; anything the farmer should read (not started, blocked, failed) as a sheet.
Future<void> showPumpOutcome(BuildContext context, PumpOutcome outcome) async {
  if (outcome.tone == Tone.success) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(content: Text(outcome.message == null ? outcome.title : '${outcome.title}. ${outcome.message}')));
    return;
  }
  await showAppSheet<void>(
    context: context,
    title: outcome.title,
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(context.space.s5, context.space.s1, context.space.s5, context.space.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (outcome.message != null)
            Text(outcome.message!, style: context.type.body.copyWith(color: context.colors.textSecondary)),
          SizedBox(height: context.space.s6),
          AppButton(
              label: 'OK',
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () => Navigator.of(context).pop()),
        ],
      ),
    ),
  );
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  required List<(String, String)> rows,
  required String action,
  bool danger = false,
  String cancel = 'Cancel',
}) async {
  final result = await showAppSheet<bool>(
    context: context,
    title: title,
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(context.space.s5, context.space.s1, context.space.s5, context.space.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(body, style: context.type.body.copyWith(color: context.colors.textSecondary)),
          if (rows.isNotEmpty) ...[
            SizedBox(height: context.space.s4),
            Container(
              padding: EdgeInsets.all(context.space.s3),
              decoration: BoxDecoration(color: context.colors.subtle, borderRadius: context.shape.controlRadius),
              child: Column(
                children: [
                  for (final (label, value) in rows)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: context.space.s1),
                      child: Row(
                        children: [
                          Expanded(child: Text(label, style: context.type.bodySm)),
                          Flexible(child: Text(value, style: context.type.bodyStrong, textAlign: TextAlign.end)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          SizedBox(height: context.space.s6),
          AppButton(
            label: action,
            variant: danger ? AppButtonVariant.danger : AppButtonVariant.primary,
            expand: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          SizedBox(height: context.space.s2),
          AppButton(
              label: cancel,
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () => Navigator.of(context).pop(false)),
        ],
      ),
    ),
  );
  return result ?? false;
}
