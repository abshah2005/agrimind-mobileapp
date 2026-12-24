import 'dart:async';

import 'package:agrimind/core/error/app_exception.dart';
import 'package:agrimind/core/error/result.dart';
import 'package:agrimind/features/assistant/assistant.dart';
import 'package:agrimind/features/fertilizer/fertilizer.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:agrimind/features/fields/fields.dart';
import 'package:agrimind/features/pump/pump.dart';
import 'package:agrimind/features/irrigation/irrigation.dart';
import 'package:agrimind/features/notifications/notifications.dart';
import 'package:agrimind/features/prices/prices.dart';
import 'package:agrimind/features/quota/quota.dart';
import 'package:agrimind/core/time/day_key.dart';

import 'fixtures.dart' as fx;

/// In-memory repositories: widget tests run the real screens and providers without a backend.

class FakeFieldsRepository implements FieldsRepository {
  FakeFieldsRepository({List<Field>? fields, this.fail = false}) : fields = fields ?? [fx.field()];

  final List<Field> fields;
  final bool fail;

  @override
  Future<Result<List<Field>>> list() async => fail ? const Failure(NetworkException()) : Success(fields);

  @override
  Future<Result<SensorReading>> sensorReading(int fieldId) async => Success(
        SensorReading(
          fieldId: fieldId,
          soilMoisture: 23,
          temperature: 20,
          humidity: 56,
          simulated: true,
          timestamp: DateTime.utc(2026, 12, 11, 11, 59),
        ),
      );

  /// PATCH bodies sent, in order.
  final List<Map<String, Object?>> updates = [];
  final List<int> removed = [];

  @override
  Future<Result<FieldDetail>> detail(int fieldId) async {
    final f = fields.firstWhere((f) => f.id == fieldId);
    return Success(FieldDetail(
      field: f,
      device: f.deviceId == null
          ? null
          : DeviceStatus(deviceId: f.deviceId!, online: f.deviceOnline, lastSeenSecondsAgo: 4680),
    ));
  }

  @override
  Future<Result<void>> update(int fieldId, Map<String, Object?> changes) async {
    updates.add(changes);
    return const Success(null);
  }

  @override
  Future<Result<void>> remove(int fieldId) async {
    removed.add(fieldId);
    fields.removeWhere((f) => f.id == fieldId);
    return const Success(null);
  }

  @override
  Future<Result<List<String>>> crops() async =>
      const Success(['Cabbage', 'Cucumber', 'GreenChilli', 'Capsicum', 'Carrot']);

  @override
  Future<Result<List<FieldEvent>>> events(int fieldId, {int limit = 100}) async => Success(fieldEventsFixture);

  @override
  Future<Result<SensorHistory>> sensorHistory(int fieldId, {int hours = 24}) async => Success(
        SensorHistory(
          hours: hours,
          simulated: true,
          points: [
            for (var i = 0; i < 12; i++)
              SensorPoint(time: DateTime.utc(2026, 12, 11, i), moisture: 30 - i * 0.6, simulated: true),
          ],
        ),
      );
}

final fieldEventsFixture = <FieldEvent>[
  FieldEvent(
    id: 3,
    time: DateTime.utc(2026, 12, 11, 11, 16),
    kind: 'mode',
    detail: 'Pump mode set to manual',
    actor: 'ali.raza',
  ),
  FieldEvent(
    id: 2,
    time: DateTime.utc(2026, 12, 10, 8, 59),
    kind: 'stop',
    detail: 'Pump stopped',
    litres: 403950,
    run: EventRun(
      status: 'completed',
      trigger: RunTrigger.auto,
      simulated: true,
      startedAt: DateTime.utc(2026, 12, 10, 4, 30),
      endedAt: DateTime.utc(2026, 12, 10, 8, 59),
      ledgerStatus: LedgerStatus.pending,
    ),
  ),
  FieldEvent(
    id: 1,
    time: DateTime.utc(2026, 12, 10, 4, 30),
    kind: 'start',
    detail: 'Pump started',
    actor: 'system',
    litres: 403950,
    run: EventRun(
      status: 'completed',
      trigger: RunTrigger.auto,
      simulated: true,
      startedAt: DateTime.utc(2026, 12, 10, 4, 30),
      endedAt: DateTime.utc(2026, 12, 10, 8, 59),
      ledgerStatus: LedgerStatus.pending,
    ),
  ),
];

class FakeIrrigationRepository implements IrrigationRepository {
  /// What-if moistures asked for, in order.
  final List<double> whatIfAsked = [];

  @override
  Future<Result<IrrigationAdvice>> advice(int fieldId, {double? whatIfMoisture}) async {
    if (whatIfMoisture == null) return Success(fx.advice());
    whatIfAsked.add(whatIfMoisture);
    final dry = whatIfMoisture < 25;
    return Success(fx.advice(irrigate: dry, moisture: whatIfMoisture, mm: (25 - whatIfMoisture) * 5));
  }

  @override
  Future<Result<List<PolicyResult>>> policyResults() async => const Success([
        PolicyResult(policy: 'LSTM policy', waterMm: 416, stressDays: 0, wastedMm: 16, savingPct: 38.4),
        PolicyResult(policy: 'Expert rule', waterMm: 400, stressDays: 0, wastedMm: 17, savingPct: 40.7),
        PolicyResult(policy: 'Fixed 30 mm every 5 days', waterMm: 675, stressDays: 7.5, wastedMm: 291, savingPct: 0),
      ]);

  @override
  Future<Result<WeatherForecast>> weather(int fieldId) async => Success(
        WeatherForecast(
          place: 'Lahore',
          isDefaultLocation: true,
          stale: false,
          source: 'open-meteo',
          fetchedAt: DateTime.utc(2026, 12, 11, 10),
          days: [
            WeatherDay(date: DayKey.parse('2026-12-11'), rainMm: 1.3, tempC: 20, et0Mm: 2.1),
            WeatherDay(date: DayKey.parse('2026-12-12'), rainMm: 0, tempC: 19, et0Mm: 2.0),
            for (var d = 13; d <= 17; d++)
              WeatherDay(date: DayKey.parse('2026-12-$d'), rainMm: 0, tempC: 18, et0Mm: 2.0),
          ],
        ),
      );
}

class FakePricesRepository implements PricesRepository {
  final List<String> forecastsAsked = [];

  @override
  Future<Result<PriceForecast>> forecast(String crop) async {
    forecastsAsked.add(crop);
    return Success(
        fx.forecast(crop: crop, sell: crop == 'Carrot' ? SellAdvice.wait : SellAdvice.sellNow, daysAhead: 3));
  }

  @override
  Future<Result<PriceHistory>> history(String crop, {required int days}) async => Success(
        PriceHistory(
          crop: crop,
          unit: 'Rs per 100 kg',
          points: [
            for (var i = 0; i < 20; i++)
              PricePoint(date: DayKey.parse('2026-11-20').addDays(i), price: 8800 + (i * 23) % 600),
          ],
        ),
      );

  @override
  Future<Result<PriceBacktest?>> backtest(String crop) async => const Success(
        PriceBacktest(crop: 'Cabbage', served: 'naive', models: [
          PriceModelScore(type: 'naive', folds: 5, mase: 1, maeDay7: 1002, picp80: 0.87),
          PriceModelScore(type: 'lstm', folds: 5, mase: 1.045, maeDay7: 987, picp80: 0.8, directionalAccuracy: 0.55),
          PriceModelScore(type: 'seasonal_naive', folds: 5, mase: 1.61, maeDay7: 1368, directionalAccuracy: 0.46),
        ]),
      );

  @override
  Future<Result<DateTime?>> lastSync() async => Success(DateTime.utc(2026, 12, 11, 10, 16));
}

class FakeQuotaRepository implements QuotaRepository {
  FakeQuotaRepository({this.fail = false});
  final bool fail;

  @override
  Future<Result<List<LedgerRecord>>> activity({int limit = 100}) async => Success([
        LedgerRecord(
          kind: LedgerKind.water,
          time: DateTime.utc(2026, 12, 11, 11, 46),
          detail: '397,100 L water use',
          txHash: '0xabc1234567890def',
          explorerLink: 'https://sepolia.etherscan.io/tx/0xabc1234567890def',
        ),
        for (var i = 0; i < 6; i++)
          LedgerRecord(
            kind: LedgerKind.water,
            time: DateTime.utc(2026, 12, 10 - i, 10),
            detail: '40$i,000 L water use',
            txHash: '0x00000000000000$i',
          ),
        LedgerRecord(
          kind: LedgerKind.quota,
          time: DateTime.utc(2026, 12, 11, 10, 16),
          detail: 'Quota for Rabi 2026-27: 9,000,000 L water, 450 kg fertilizer',
          txHash: '0xfeedfeedfeedfeed',
        ),
      ]);

  final List<String> askedFor = [];

  @override
  Future<Result<SeasonQuota>> forFarmer(String farmerAddress) async {
    askedFor.add(farmerAddress);
    return fail ? const Failure(ServerException('Ledger unreachable', 503)) : const Success(fx.quota);
  }
}

/// A pump that behaves like the backend: start may be refused, a started run can be stopped.
class FakePumpRepository implements PumpRepository {
  FakePumpRepository({this.refuseWith, this.workerRunning = true});

  /// The backend's background worker; while stopped, start answers 503 WORKER_UNAVAILABLE.
  bool workerRunning;

  /// When set, start answers "not started" with this decision.
  final DecisionAction? refuseWith;
  bool running = false;
  PumpMode mode = PumpMode.manual;
  final List<String> calls = [];

  /// The Idempotency-Key sent with each start and stop.
  final List<String?> keys = [];

  /// How many start answers get lost (a timeout) before one arrives.
  int dropAnswers = 0;

  PumpDecision _decision(DecisionAction a) => PumpDecision(
        action: a,
        reason: switch (a) {
          DecisionAction.skip => 'Soil moisture is 37%, above the 25% trigger.',
          DecisionAction.blockedQuota => 'The season water quota is used up.',
          DecisionAction.blockedQuotaUnverified => 'The quota ledger could not be read.',
          DecisionAction.start => 'Soil is dry.',
        },
        litres: a == DecisionAction.start ? 133835 : 0,
        waterMm: a == DecisionAction.start ? 13.2 : 0,
        soilMoisture: 23,
        time: DateTime.utc(2026, 12, 11, 11, 27),
      );

  PumpStatus get _status => PumpStatus(
        fieldId: 1,
        mode: mode,
        running: running,
        litresPerMinute: 1500,
        plannedLitres: running ? 133835 : 0,
        deviceOnline: false,
        hasDevice: true,
        stopRequested: false,
        ledgerPending: 0,
        runStatus: running ? 'running' : null,
        startedAt: running ? DateTime.utc(2026, 12, 11, 11, 30) : null,
        elapsedMinutes: running ? 30 : null,
        trigger: running ? RunTrigger.manual : null,
        lastDecision: _decision(DecisionAction.skip),
      );

  @override
  Future<Result<PumpStatus>> status(int fieldId) async => Success(_status);

  @override
  Future<Result<PumpStatus>> setMode(int fieldId, PumpMode m) async {
    calls.add('mode:${m.name}');
    mode = m;
    return Success(_status);
  }

  @override
  Future<Result<PumpActionResult>> checkNow(int fieldId) async {
    calls.add('check');
    return Success(PumpActionResult(acted: false, decision: _decision(DecisionAction.skip)));
  }

  @override
  Future<Result<WorkerStatus>> workerStatus() async => Success(WorkerStatus(running: workerRunning));

  @override
  Future<Result<PumpActionResult>> start(int fieldId, {String? idempotencyKey}) async {
    calls.add('start');
    keys.add(idempotencyKey);
    if (dropAnswers > 0) {
      dropAnswers--;
      return const Failure(RequestTimeoutException());
    }
    if (!workerRunning) {
      return const Failure(ServerException(
        'The background worker is not running, so pumps cannot be started.',
        503,
        'WORKER_UNAVAILABLE',
        'Background service band hai, is liye pump abhi start nahi ho sakta.',
      ));
    }
    if (refuseWith != null) return Success(PumpActionResult(acted: false, decision: _decision(refuseWith!)));
    running = true;
    return Success(PumpActionResult(acted: true, decision: _decision(DecisionAction.start)));
  }

  @override
  Future<Result<PumpStopResult>> stop(int fieldId, {String? idempotencyKey}) async {
    keys.add(idempotencyKey);
    calls.add('stop');
    running = false;
    return const Success(PumpStopResult(waitingForDevice: false, litres: 45000, ledgerStatus: LedgerStatus.recorded));
  }
}

class FakeFertilizerRepository implements FertilizerRepository {
  @override
  Future<Result<FertilizerPlan>> plan({
    required String crop,
    required int cropDay,
    required double areaAcre,
    String? farmerAddress,
  }) async =>
      const Success(FertilizerPlan(
        crop: 'Cabbage',
        cropDay: 52,
        areaAcre: 2.5,
        nitrogenPerAcre: 50,
        phosphorusPerAcre: 25,
        potassiumPerAcre: 25,
        seasonTotalKg: 763,
        source: 'Based on the PAU vegetable package. Confirm with a local agriculture officer before use.',
        stages: [
          FertilizerStage(
            name: 'Basal, before transplanting',
            day: 0,
            daysLeft: 0,
            status: StageStatus.past,
            ureaKg: 138,
            sspKg: 388,
            mopKg: 100,
            totalKg: 625,
          ),
          FertilizerStage(
            name: 'Top dressing',
            day: 28,
            daysLeft: 0,
            status: StageStatus.past,
            ureaKg: 138,
            sspKg: 0,
            mopKg: 0,
            totalKg: 138,
          ),
        ],
        quota: FertilizerQuotaCheck(remainingKg: 450, quotaKg: 600, seasonWithinQuota: true),
      ));
}

/// Streams a scripted reply: a tool, two pieces of text, then the reply with a pump proposal.
class FakeAssistantRepository implements AssistantRepository {
  FakeAssistantRepository({this.failWith});

  /// When set, the stream ends with this error event.
  final String? failWith;
  final List<String> asked = [];
  final List<(int, int)> feedbacks = [];
  final List<String> confirmed = [];
  final List<String> cancelled = [];

  AssistantAction _action(ActionStatus status, {String? outcome}) => AssistantAction(
        id: 'a1',
        kind: ActionKind.pumpStart,
        status: status,
        summary: 'Start the pump on Raiwind Road Cabbage for 40 mm.',
        fieldId: 1,
        expiresAt: DateTime.utc(2026, 12, 11, 12, 30),
        outcome: outcome,
        outcomeLitres: outcome == 'started' ? 404686 : null,
      );

  @override
  Stream<ChatStreamEvent> ask(
      {required String message, String? conversationId, int? fieldId, CancelToken? cancelToken}) async* {
    asked.add(message);
    yield StreamStarted(conversationId: 'c1', fieldId: fieldId);
    yield const StreamTool('get_irrigation_advice');
    if (failWith != null) {
      yield StreamFailed(message: failWith!);
      return;
    }
    yield const StreamDelta('Haan, aaj 40 mm ');
    yield const StreamDelta('paani dein.');
    yield StreamDone(ChatReply(
      conversationId: 'c1',
      text: 'Haan, aaj 40 mm paani dein.',
      traceId: 42,
      isAi: true,
      provider: 'gemini',
      toolsUsed: const ['get_irrigation_advice'],
      action: _action(ActionStatus.pending),
    ));
  }

  @override
  Future<Result<List<ConversationSummary>>> conversations() async => Success([
        ConversationSummary(id: 'old', title: 'Gobi kab bechun?', updatedAt: DateTime.utc(2026, 12, 10, 9), fieldId: 1),
      ]);

  @override
  Future<Result<Conversation>> conversation(String id) async => const Success(Conversation(
        id: 'old',
        title: 'Gobi kab bechun?',
        fieldId: 1,
        messages: [
          ChatMessage(speaker: Speaker.me, text: 'Gobi kab bechun?'),
          ChatMessage(speaker: Speaker.assistant, text: 'Abhi bechein, agle hafte rate kam ho sakta hai.', traceId: 7),
        ],
      ));

  @override
  Future<Result<void>> feedback(int traceId, int value) async {
    feedbacks.add((traceId, value));
    return const Success(null);
  }

  @override
  Future<Result<AssistantAction>> action(String id) async => Success(_action(ActionStatus.pending));

  @override
  Future<Result<AssistantAction>> confirm(String id) async {
    confirmed.add(id);
    return Success(_action(ActionStatus.confirmed, outcome: 'started'));
  }

  @override
  Future<Result<AssistantAction>> cancel(String id) async {
    cancelled.add(id);
    return Success(_action(ActionStatus.cancelled));
  }
}

/// An inbox with one page of three notices (two unread) and a second page of one.
class FakeNotificationsRepository implements NotificationsRepository {
  final List<int> read = [];
  int readAllCalls = 0;
  final List<List<NotificationPreference>> saved = [];

  static AppNotification notice(int id,
          {bool unread = true, String screen = 'pump', DateTime? at, String sev = 'warn'}) =>
      AppNotification(
        id: id,
        category: 'pump',
        kind: 'pump.finished',
        severity: NoticeSeverity.parse(sev),
        title: 'Notice $id',
        body: 'Body $id',
        link: NoticeLink(screen: NoticeScreen.parse(screen), fieldId: 1),
        createdAt: at ?? DateTime.utc(2026, 12, 11, 11, 59 - id),
        fieldId: 1,
        readAt: unread ? null : DateTime.utc(2026, 12, 11, 12),
      );

  List<AppNotification> get _first => [
        notice(1, unread: readAllCalls == 0 && !read.contains(1)),
        notice(2, screen: 'quota', sev: 'good', unread: readAllCalls == 0 && !read.contains(2)),
        notice(3, unread: false, at: DateTime.utc(2026, 12, 9, 8)),
      ];

  int get _unread => _first.where((n) => !n.isRead).length;

  @override
  Future<Result<NotificationPage>> page({String? cursor, int limit = 30, bool unreadOnly = false}) async {
    if (cursor == 'p2') {
      return Success(
          NotificationPage(items: [notice(4, unread: false, at: DateTime.utc(2026, 12, 1, 8))], unread: _unread));
    }
    final items = unreadOnly ? _first.where((n) => !n.isRead).toList() : _first;
    return Success(NotificationPage(items: items, unread: _unread, nextCursor: unreadOnly ? null : 'p2'));
  }

  @override
  Future<Result<int>> unreadCount() async => Success(_unread);

  @override
  Future<Result<AppNotification>> markRead(int id) async {
    read.add(id);
    return Success(notice(id, unread: false));
  }

  @override
  Future<Result<int>> markAllRead() async {
    readAllCalls++;
    return const Success(2);
  }

  @override
  Future<Result<List<NotificationPreference>>> preferences() async => const Success([
        NotificationPreference(category: 'pump', label: 'Pump events', locked: false, inApp: true, push: true),
        NotificationPreference(category: 'account', label: 'Account', locked: true, inApp: true, push: true),
      ]);

  @override
  Future<Result<List<NotificationPreference>>> savePreferences(List<NotificationPreference> items) async {
    saved.add(items);
    return Success(items);
  }
}

/// Phone push without Firebase: the test drives permission, tokens and messages.
class FakePushMessaging implements PushMessaging {
  FakePushMessaging({this.current = PushPermission.notDetermined, this.answer = PushPermission.granted});

  PushPermission current;

  /// What the phone's own dialog answers.
  PushPermission answer;
  String? fcmToken = 'fcm-token-0123456789abcdef';
  int deleted = 0;
  int asked = 0;
  PushMessage? launchedFrom;
  final foreground = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushMessage>.broadcast();
  final refreshes = StreamController<String>.broadcast();

  @override
  Future<PushPermission> permission() async => current;
  @override
  Future<PushPermission> requestPermission() async {
    asked++;
    return current = answer;
  }

  @override
  Future<String?> token() async => fcmToken;
  @override
  Future<void> deleteToken() async => deleted++;
  @override
  Stream<String> get tokenRefreshes => refreshes.stream;
  @override
  Stream<PushMessage> get foregroundMessages => foreground.stream;
  @override
  Stream<PushMessage> get openedMessages => opened.stream;
  @override
  Future<PushMessage?> initialMessage() async {
    final m = launchedFrom;
    launchedFrom = null;
    return m;
  }
}

class FakePushDevicesRepository implements PushDevicesRepository {
  final List<(String, String)> registered = [];
  int tests = 0;

  @override
  Future<Result<bool>> register({required String token, required String appVersion}) async {
    registered.add((token, appVersion));
    return const Success(true);
  }

  @override
  Future<Result<({int devices, bool configured})>> sendTest() async {
    tests++;
    return const Success((devices: 1, configured: true));
  }
}
