import 'dart:convert';

import 'package:agrimind/features/assistant/data/sse.dart';
import 'package:flutter_test/flutter_test.dart';

Stream<List<int>> chunks(List<String> parts) => Stream.fromIterable(parts.map(utf8.encode));

void main() {
  test('events with names and data; keep-alive comments are skipped', () async {
    final events = await parseSse(chunks([
      ': ping\n\n',
      'event: start\ndata: {"conversation_id":"c1"}\n\n',
      'event: delta\ndata: {"text":"Paani"}\n\n',
    ])).toList();
    expect(events, [
      (event: 'start', data: '{"conversation_id":"c1"}'),
      (event: 'delta', data: '{"text":"Paani"}'),
    ]);
  });

  test('a message split across chunks, even mid-line and mid-character', () async {
    final bytes = utf8.encode('event: delta\ndata: {"text":"بارش"}\n\n');
    final events =
        await parseSse(Stream.fromIterable([bytes.sublist(0, 9), bytes.sublist(9, 25), bytes.sublist(25)])).toList();
    expect(events.single.data, '{"text":"بارش"}');
  });

  test('multi-line data is joined with newlines; default event name is message', () async {
    final events = await parseSse(chunks(['data: a\ndata: b\n\n'])).toList();
    expect(events.single, (event: 'message', data: 'a\nb'));
  });

  test('a last message without the closing blank line is still delivered', () async {
    final events = await parseSse(chunks(['event: done\ndata: {}'])).toList();
    expect(events.single.event, 'done');
  });
}
