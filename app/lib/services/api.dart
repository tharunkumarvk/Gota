// api.dart - talks to our FastAPI backend.
//
// The app never NEEDS the backend: saving, the 3D world, lessons and the
// offline coach all work without internet. The backend adds the daily
// news cards, the public forecast scorecard and friendlier AI answers.
//
// Privacy: we only ever send a coach question. Never names, amounts,
// dreams or anything else about the player.
//
// Every call returns null if the server can't be reached, so the screens
// can simply show "offline" instead of crashing.

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../logic/lesson.dart';

class Api {
  Api(this.baseUrl);

  /// For example "http://192.168.1.5:8000" when you run the backend on your
  /// laptop (see backend/README.md). Empty means "offline only".
  final String baseUrl;

  static const _timeout = Duration(seconds: 8);

  bool get hasServer => baseUrl.trim().isNotEmpty;

  Uri _url(String path) {
    final base = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base$path');
  }

  Future<dynamic> _getJson(String path) async {
    if (!hasServer) return null;
    try {
      final response = await http.get(_url(path)).timeout(_timeout);
      if (response.statusCode != 200) return null;
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      return null; // no internet, wrong address, server asleep...
    }
  }

  Future<List<NewsCard>?> news({int limit = 5}) async {
    final data = await _getJson('/news?limit=$limit');
    if (data is! List) return null;
    return data.map((j) => NewsCard.fromJson(j as Map<String, dynamic>)).toList();
  }

  /// The public scorecard: how good the app's own forecasts have been.
  Future<Map<String, dynamic>?> scorecard() async {
    final data = await _getJson('/scorecard');
    return data is Map<String, dynamic> ? data : null;
  }

  /// Ask the coach on the server. Returns the JSON answer or null.
  Future<Map<String, dynamic>?> askCoach(String question) async {
    if (!hasServer) return null;
    try {
      final response = await http
          .post(
            _url('/coach/ask'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'question': question}),
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;
      return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
