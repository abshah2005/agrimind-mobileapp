import 'dart:async';
import 'dart:convert';

/// One server-sent event: `event: <name>` and the joined `data:` lines.
typedef SseMessage = ({String event, String data});

/// Turns a byte stream into server-sent events (text/event-stream). Comment lines (`: ping`,
/// the backend's keep-alive) and events without data are skipped. Pure stream transform, so
/// it is unit-tested without a server.
Stream<SseMessage> parseSse(Stream<List<int>> bytes) async* {
  var event = 'message';
  final data = <String>[];
  await for (final line in bytes.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter())) {
    if (line.isEmpty) {
      if (data.isNotEmpty) yield (event: event, data: data.join('\n'));
      event = 'message';
      data.clear();
      continue;
    }
    if (line.startsWith(':')) continue;
    final colon = line.indexOf(':');
    final field = colon < 0 ? line : line.substring(0, colon);
    var value = colon < 0 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);
    switch (field) {
      case 'event':
        event = value;
      case 'data':
        data.add(value);
    }
  }
  if (data.isNotEmpty) yield (event: event, data: data.join('\n'));
}
