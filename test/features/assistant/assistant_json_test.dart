import 'package:agrimind/core/ui/tone.dart';
import 'package:agrimind/features/assistant/application/assistant_wording.dart';
import 'package:agrimind/features/assistant/assistant.dart';
import 'package:agrimind/features/assistant/data/dto/assistant_json.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> actionJson({String status = 'pending', Map<String, dynamic>? result}) => {
      'action_id': 'a1',
      'kind': 'pump_start',
      'status': status,
      'summary': 'Start the pump on Raiwind Road Cabbage for 40 mm (404,686 L).',
      'field_id': 1,
      'params': {'advice_irrigate': false},
      'created_at': '2026-12-11T11:00:00Z',
      'expires_at': '2026-12-11T11:15:00Z',
      'resolved_at': null,
      'result': result,
    };

void main() {
  test('done event carries the full reply with its proposal and sources', () {
    final e = AssistantJson.event('done', {
      'type': 'done',
      'reply': {
        'conversation_id': 'c1',
        'reply': 'Haan, aaj paani dein [1].',
        'trace_id': 42,
        'mode': 'ai',
        'provider': 'gemini',
        'model': 'x',
        'language': 'roman_ur',
        'note': null,
        'tools_used': ['get_irrigation_advice', 'get_weather_forecast'],
        'sources': [
          {'n': 1, 'title': 'Vegetable guide', 'publisher': 'PARC', 'page': 12, 'url': 'https://example.org/g.pdf'},
        ],
        'pending_action': actionJson(),
      },
    }) as StreamDone;
    expect(e.reply.traceId, 42);
    expect(e.reply.isAi, isTrue);
    expect(e.reply.sources.single.page, 12);
    expect(e.reply.action!.adviceSaysNoIrrigation, isTrue);
    expect(replyFootnote(e.reply), 'Based on: irrigation advice, weather forecast. AI (gemini).');
  });

  test('other event types', () {
    expect(AssistantJson.event('start', {'conversation_id': 'c1', 'field_id': 1}), isA<StreamStarted>());
    expect((AssistantJson.event('tool', {'name': 'get_weather_forecast'}) as StreamTool).name, 'get_weather_forecast');
    expect((AssistantJson.event('delta', {'text': 'Haan'}) as StreamDelta).text, 'Haan');
    expect(AssistantJson.event('reset', {}), isA<StreamReset>());
    final failed = AssistantJson.event('error', {
      'error': {'code': 'LLM_BUDGET', 'message': 'Daily limit reached.', 'message_ur': 'Aaj ki had poori.'},
    }) as StreamFailed;
    expect(failed.code, 'LLM_BUDGET');
    expect(AssistantJson.event('something_new', {}), isNull);
  });

  test('a proposal is open only while pending and before it expires', () {
    final a = AssistantJson.action(actionJson());
    expect(a.isOpenAt(DateTime.utc(2026, 12, 11, 11, 5)), isTrue);
    expect(a.isOpenAt(DateTime.utc(2026, 12, 11, 11, 20)), isFalse);
    expect(actionOutcome(a, expired: true), ('Expired', Tone.neutral));
  });

  test('outcomes after confirm', () {
    final started =
        AssistantJson.action(actionJson(status: 'confirmed', result: {'outcome': 'started', 'litres': 404686}));
    expect(actionOutcome(started, expired: false), ('Pump started (404,686 L planned)', Tone.success));
    final refused = AssistantJson.action(
      actionJson(status: 'confirmed', result: {'outcome': 'not_started', 'reason': 'Quota used up.'}),
    );
    expect(actionOutcome(refused, expired: false).$1, 'Not started: Quota used up.');
    final workerDown = AssistantJson.action(actionJson(
      status: 'failed',
      result: {'outcome': 'failed', 'code': 'WORKER_UNAVAILABLE', 'reason': 'The background worker is not running.'},
    ));
    final (text, tone) = actionOutcome(workerDown, expired: false);
    expect(text, startsWith('Pump abhi start nahi ho sakta'));
    expect(tone, Tone.warning);
  });

  test('tool activity wording', () {
    expect(toolActivity('get_weather_forecast'), 'Checking weather forecast…');
    expect(toolActivity('brand_new_tool'), 'Checking brand new tool…');
  });

  test('conversation messages', () {
    final c = AssistantJson.conversation({
      'id': 'c1',
      'title': 'Aaj paani',
      'field_id': 1,
      'messages': [
        {
          'role': 'user',
          'content': 'Aaj paani dun?',
          'created_at': '2026-12-11T11:00:00Z',
          'trace_id': null,
          'action_id': null
        },
        {
          'role': 'assistant',
          'content': 'Haan.',
          'created_at': '2026-12-11T11:00:05Z',
          'trace_id': 42,
          'action_id': 'a1'
        },
      ],
    });
    expect(c.messages.map((m) => m.speaker), [Speaker.me, Speaker.assistant]);
    expect(c.messages.last.actionId, 'a1');
  });
}
