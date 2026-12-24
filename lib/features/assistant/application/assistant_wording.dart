import '../../../core/format/fmt.dart';
import '../../../core/ui/tone.dart';
import '../models/assistant_models.dart';

/// Tool names in the farmer's words (same list as the web dashboard).
const Map<String, String> _toolNames = {
  'list_my_fields': 'your fields',
  'get_field_status': 'field sensor',
  'get_irrigation_advice': 'irrigation advice',
  'get_pump_status': 'pump status',
  'get_weather_forecast': 'weather forecast',
  'get_price_forecast': 'price forecast',
  'get_selling_advice': 'selling advice',
  'get_price_history': 'price history',
  'get_fertilizer_plan': 'fertilizer plan',
  'get_quota_status': 'blockchain quota',
  'list_farmers': 'farmer list',
  'get_farmer_overview': 'farmer overview',
  'propose_pump_start': 'pump proposal',
  'propose_pump_stop': 'pump proposal',
  'search_knowledge_base': 'farming documents',
};

String _tool(String name) => _toolNames[name] ?? name.replaceAll('_', ' ');

/// "Checking weather forecast…" while the assistant uses a tool.
String toolActivity(String name) => 'Checking ${_tool(name)}…';

/// "Based on: irrigation advice, weather forecast. AI (gemini)."
String replyFootnote(ChatReply r) {
  final tools = {for (final t in r.toolsUsed) _tool(t)}.toList();
  return [
    if (tools.isNotEmpty) 'Based on: ${tools.join(', ')}.',
    r.isAi ? 'AI${r.provider == null ? '' : ' (${r.provider})'}.' : 'Built-in rules.',
    if (r.note != null && r.note!.isNotEmpty) r.note!,
  ].join(' ');
}

/// Starter questions for an empty chat (Roman Urdu, as farmers type them).
const List<String> farmerChips = [
  'Aaj paani dun ya nahi?',
  'Pani chala do',
  'Gobi kab bechun?',
  'Agle 3 din baarish hogi?',
  'Mera paani ka quota kitna bacha hai?',
  'Quota khatam ho jaye to kya hoga?',
];

const List<String> governmentChips = [
  'Kaun kaun se farmers hain?',
  'Gajar ka rate agle hafte?',
  'Lahore mein kal baarish?',
  'Quota check na ho sake to pump kyun nahi chalta?',
];

/// What happened to a proposal, once it is no longer open.
(String, Tone) actionOutcome(AssistantAction a, {required bool expired}) {
  switch (a.outcome) {
    case 'started':
      return (
        'Pump started${a.outcomeLitres == null ? '' : ' (${Fmt.grouped(a.outcomeLitres!)} L planned)'}',
        Tone.success
      );
    case 'not_started':
      return ('Not started: ${a.outcomeReason ?? 'the checks did not allow it'}', Tone.warning);
    case 'stopping':
      return ('Stop sent to the pump', Tone.success);
    case 'stopped':
      return ('Pump stopped', Tone.success);
    // The server's background service is stopped (ADR-0020): calm, and retrying now won't help.
    case 'failed' when a.outcomeCode == 'WORKER_UNAVAILABLE':
      return (
        'Pump abhi start nahi ho sakta: automatic irrigation is paused on the server. Try again later.',
        Tone.warning
      );
    case 'failed':
      return ('Could not run: ${a.outcomeReason ?? 'unknown error'}', Tone.danger);
    case 'withdrawn':
      return ('Withdrawn', Tone.neutral);
  }
  if (expired) return ('Expired', Tone.neutral);
  return switch (a.status) {
    ActionStatus.cancelled => ('Cancelled', Tone.neutral),
    ActionStatus.expired => ('Expired', Tone.neutral),
    ActionStatus.failed => ('Failed', Tone.danger),
    _ => (a.status.name, Tone.neutral),
  };
}
