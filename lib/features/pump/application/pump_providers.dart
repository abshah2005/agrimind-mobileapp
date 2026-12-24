import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/async/ref_x.dart';
import '../../../core/config/app_config.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/error/result.dart';
import '../../../core/format/fmt.dart';
import '../../../core/ui/tone.dart';
import '../../fields/fields.dart';
import '../data/pump_repository.dart';
import '../models/pump_status.dart';

/// A field's pump status. Polled every 10 s while a run is active (to follow it), else 30 s.
final pumpStatusProvider = FutureProvider.autoDispose.family<PumpStatus, int>((ref, fieldId) async {
  final status = (await ref.watch(pumpRepositoryProvider).status(fieldId)).getOrThrow();
  ref.refreshEvery(status.running ? const Duration(seconds: 10) : AppConfig.livePollInterval);
  return status;
});

/// The background worker's state, polled on the live interval while a pump screen shows it.
final workerStatusProvider = FutureProvider.autoDispose<WorkerStatus>((ref) async {
  ref.refreshEvery(AppConfig.livePollInterval);
  return (await ref.watch(pumpRepositoryProvider).workerStatus()).getOrThrow();
});

enum PumpBusy { starting, stopping, switchingMode, checking }

/// What happened after a pump action, for the screen to show (snackbar or sheet).
@immutable
class PumpOutcome {
  const PumpOutcome({required this.tone, required this.title, this.message, this.started = false});

  final Tone tone;
  final String title;
  final String? message;

  /// A run started, so the caller may move to the Pump tab.
  final bool started;
}

/// Makes an `Idempotency-Key` (a random UUID). A provider so tests can see the keys.
final idempotencyKeysProvider = Provider<String Function()>((ref) => const Uuid().v4);

/// Pump actions for one field. State is which action is in flight (buttons show it and ignore
/// taps meanwhile). Each action returns an outcome for the caller to show, and refreshes the
/// data the action changed.
class PumpActionsViewModel extends Notifier<PumpBusy?> {
  PumpActionsViewModel(this.fieldId);
  final int fieldId;

  @override
  PumpBusy? build() => null;

  PumpRepository get _repo => ref.read(pumpRepositoryProvider);

  /// Pause before the one retry after a lost answer.
  static const Duration retryDelay = Duration(seconds: 2);

  /// One key per button press (backend ADR-0024). If the answer is lost (timeout, connection
  /// dropped) the request is sent once more with the same key: a start the server already did
  /// comes back as that run, not as `PUMP_RUNNING`, and nothing runs twice.
  Future<Result<T>> _onceWithRetry<T>(Future<Result<T>> Function(String key) send) async {
    final key = _newKey();
    final first = await send(key);
    if (first case Failure(error: NetworkException() || RequestTimeoutException())) {
      await Future<void>.delayed(retryDelay);
      if (!ref.mounted) return first;
      return send(key);
    }
    return first;
  }

  String _newKey() => ref.read(idempotencyKeysProvider)();

  Future<PumpOutcome?> start() => _run(PumpBusy.starting, () async {
        final result = await _onceWithRetry((key) => _repo.start(fieldId, idempotencyKey: key));
        return switch (result) {
          Success(:final data) => describeStart(data),
          Failure(:final error) => _failed('The pump did not start', error),
        };
      });

  Future<PumpOutcome?> stop() => _run(PumpBusy.stopping, () async {
        final result = await _onceWithRetry((key) => _repo.stop(fieldId, idempotencyKey: key));
        return switch (result) {
          Success(:final data) => describeStop(data),
          Failure(:final error) => _failed('The pump did not stop', error),
        };
      });

  Future<PumpOutcome?> setMode(PumpMode mode) => _run(PumpBusy.switchingMode, () async {
        final result = await _repo.setMode(fieldId, mode);
        return switch (result) {
          Success() => PumpOutcome(
              tone: Tone.success,
              title: mode == PumpMode.auto ? 'Automatic mode on' : 'Manual mode on',
              message: mode == PumpMode.auto
                  ? 'AgriMind starts the pump when the soil is dry and your quota allows.'
                  : 'The pump starts only when you press Start.',
            ),
          Failure(:final error) => _failed('Mode not changed', error),
        };
      });

  Future<PumpOutcome?> checkNow() => _run(PumpBusy.checking, () async {
        final result = await _repo.checkNow(fieldId);
        return switch (result) {
          Success(data: PumpActionResult(acted: true)) => const PumpOutcome(
              tone: Tone.success,
              title: 'Pump started',
              message: 'Automatic mode started it because the soil is dry.',
              started: true,
            ),
          // The latest-check card shows the new decision itself.
          Success() => null,
          Failure(:final error) => _failed('Could not check', error),
        };
      });

  Future<PumpOutcome?> _run(PumpBusy busy, Future<PumpOutcome?> Function() action) async {
    if (state != null) return null; // one action at a time: no double start
    state = busy;
    final outcome = await action();
    if (!ref.mounted) return outcome;
    state = null;
    // Everything a pump action can change.
    ref.invalidate(pumpStatusProvider(fieldId));
    ref.invalidate(fieldEventsProvider(fieldId));
    ref.invalidate(fieldsProvider);
    ref.invalidate(workerStatusProvider);
    return outcome;
  }

  PumpOutcome _failed(String title, AppException error) => describeFailure(title, error);
}

final pumpActionsProvider = NotifierProvider.autoDispose.family<PumpActionsViewModel, PumpBusy?, int>(
  PumpActionsViewModel.new,
);

/// Words a failed pump action. `WORKER_UNAVAILABLE` (the server's background service is
/// stopped) is not "server offline": it is shown calmly with the backend's Roman Urdu message,
/// and retrying right away will not help.
@visibleForTesting
PumpOutcome describeFailure(String title, AppException error) => switch (error.code) {
      'WORKER_UNAVAILABLE' => PumpOutcome(
          tone: Tone.warning,
          title: 'Pump abhi start nahi ho sakta',
          message: error.messageUr ?? error.message,
        ),
      'PUMP_RUNNING' => PumpOutcome(tone: Tone.danger, title: 'The pump is already running', message: error.message),
      'PUMP_NOT_RUNNING' => PumpOutcome(tone: Tone.danger, title: 'The pump is not running', message: error.message),
      _ => PumpOutcome(tone: Tone.danger, title: title, message: error.message),
    };

/// Words a start (or a check that could start) for the farmer. The backend may decide not to start.
@visibleForTesting
PumpOutcome describeStart(PumpActionResult r) {
  final d = r.decision;
  if (r.acted) {
    return PumpOutcome(
      tone: Tone.success,
      title: 'Pump started',
      message: d == null ? null : '${Fmt.litres(d.litres)} planned for ${Fmt.decimal(d.waterMm)} mm.',
      started: true,
    );
  }
  return switch (d?.action) {
    DecisionAction.blockedQuota => PumpOutcome(
        tone: Tone.danger,
        title: 'Not started: water quota used up',
        message: d!.reason,
      ),
    DecisionAction.blockedQuotaUnverified => PumpOutcome(
        tone: Tone.warning,
        title: 'Not started: quota could not be checked',
        message: '${d!.reason} Your agriculture office can start it for you if the crop is stressed.',
      ),
    DecisionAction.skip => PumpOutcome(tone: Tone.info, title: 'No watering needed now', message: d!.reason),
    _ => PumpOutcome(tone: Tone.info, title: 'The pump did not start', message: r.note ?? d?.reason),
  };
}

@visibleForTesting
PumpOutcome describeStop(PumpStopResult r) {
  if (r.waitingForDevice) {
    return const PumpOutcome(
      tone: Tone.info,
      title: 'Stopping the pump',
      message: 'Stop sent to the sensor box. The water used is recorded as soon as it confirms.',
    );
  }
  final litres = r.litres;
  final ledger = switch (r.ledgerStatus) {
    LedgerStatus.recorded => 'Recorded on the quota ledger.',
    LedgerStatus.pending => 'It will be recorded on the quota ledger when it is reachable.',
    LedgerStatus.failed => 'Recording on the quota ledger failed; AgriMind keeps retrying.',
    _ => null,
  };
  return PumpOutcome(
    tone: Tone.success,
    title: 'Pump stopped',
    message: [
      if (litres != null) '${Fmt.litres(litres)} used.',
      if (ledger != null) ledger,
      if (litres == null && r.note != null) r.note!,
    ].join(' '),
  );
}
