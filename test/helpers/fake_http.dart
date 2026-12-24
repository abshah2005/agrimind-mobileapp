import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A scripted backend for Dio: each request goes to [handle], which returns status and JSON
/// body (or throws a DioException for a network failure). Records every request it sees.
class FakeBackend implements HttpClientAdapter {
  FakeBackend(this.handle);

  final Future<(int, Object?)> Function(RequestOptions o) handle;
  final List<RequestOptions> requests = [];

  int count(String path) => requests.where((r) => r.path == path).length;

  @override
  Future<ResponseBody> fetch(
      RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final (status, body) = await handle(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> sessionJson({String token = 'access-1', String? refresh = 'sid.secret-1', int expiresIn = 900}) =>
    {
      'token': token,
      'token_type': 'bearer',
      'expires_in': expiresIn,
      'session_id': 'sid',
      'client': 'mobile',
      if (refresh != null) 'refresh_token': refresh,
      'refresh_expires_in': 2592000,
      'user': {
        'username': 'ali.raza',
        'name': 'Ali Raza',
        'role': 'farmer',
        'farmer_address': '0x70997970C51812dc3A010C7d01b50e0d17dc79C8',
        'must_change_password': false,
        'preferred_language': 'roman_ur',
      },
    };

Map<String, dynamic> errorJson(String code, [String message = 'error']) => {
      'detail': message,
      'error': {'code': code, 'message': message},
    };
