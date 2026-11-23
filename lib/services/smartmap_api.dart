import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// The SmartMap session has ended, or was never there: a signed-out request
/// is redirected to the login page, which comes back as HTML.
class SessionEndedException implements Exception {
  const SessionEndedException();

  @override
  String toString() =>
      'Sesi anda telah tamat. Sila muat semula halaman dan log masuk semula.';
}

/// The PPSKG data routes on SmartMap (routes/web.php, ppskg.*). The app sits
/// in SmartMap's ppskg-app/ folder and they sit under ppskg/api/, on the same
/// address, so the browser sends the session cookie by itself.
class SmartMapApi {
  SmartMapApi._();

  @visibleForTesting
  static http.Client client = http.Client();

  /// Sent with every change; comes from the `saya` route.
  static String? csrf;

  static const _timeout = Duration(seconds: 60);

  /// The address of one route. Empty values are left out.
  static Uri url(String path, [Map<String, String?> params = const {}]) {
    final query = {
      for (final e in params.entries)
        if (e.value case final String v when v.isNotEmpty) e.key: v,
    };
    final uri = Uri.base.resolve('../ppskg/api/$path');
    return query.isEmpty ? uri : uri.replace(queryParameters: query);
  }

  static Future<Map<String, dynamic>> get(
    String path, [
    Map<String, String?> params = const {},
  ]) async {
    final res = await client
        .get(
          url(path, params),
          headers: const {'Accept': 'application/json'},
        )
        .timeout(_timeout);
    return decode(res);
  }

  static Future<Map<String, dynamic>> post(
    String path,
    Map<String, Object?> body,
  ) async {
    final res = await client
        .post(
          url(path),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'X-CSRF-TOKEN': csrf ?? '',
          },
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    return decode(res);
  }

  /// The body of a successful answer, or a message fit to show an officer.
  @visibleForTesting
  static Map<String, dynamic> decode(http.Response res) {
    final isJson = (res.headers['content-type'] ?? '').contains('json');
    if (res.statusCode == 401 ||
        res.statusCode == 419 ||
        (!isJson && res.statusCode < 400)) {
      throw const SessionEndedException();
    }
    if (!isJson) throw Exception('Pelayan SmartMap menghadapi masalah.');
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Permintaan ditolak oleh SmartMap.');
    }
    return body;
  }
}
