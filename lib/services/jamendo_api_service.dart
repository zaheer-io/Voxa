import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';
import '../models/track.dart';

abstract class JamendoApiService {
  Future<List<Track>> fetchTracks({required int limit, required int offset});
}

class JamendoApiServiceImpl implements JamendoApiService {
  JamendoApiServiceImpl({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<List<Track>> fetchTracks({required int limit, required int offset}) async {
    final Uri uri = Uri.parse('${AppConstants.jamendoBaseUrl}${AppConstants.jamendoTracksPath}').replace(
      queryParameters: <String, String>{
        'client_id': AppConstants.jamendoClientId,
        'format': 'json',
        'limit': '$limit',
        'offset': '$offset',
        'order': 'popularity_total',
        'audioformat': 'mp32',
      },
    );

    final http.Response response;
    try {
      response = await _client.get(uri);
    } catch (_) {
      throw const JamendoApiException('Unable to connect. Check your internet connection.');
    }

    if (response.statusCode != 200) {
      throw JamendoApiException('Request failed with status ${response.statusCode}.');
    }

    final Map<String, dynamic> decoded = _decodeJson(response.body);
    if (decoded['headers']?['status'] != 'success') {
      throw const JamendoApiException('Jamendo returned an unexpected response.');
    }

    final List<dynamic> rows = decoded['results'] as List<dynamic>? ?? <dynamic>[];
    final List<Track> tracks = rows
        .whereType<Map<String, dynamic>>()
        .map(Track.fromJson)
        .where((Track track) => track.audioUrl.isNotEmpty)
        .toList(growable: false);

    return tracks;
  }

  Map<String, dynamic> _decodeJson(String rawJson) {
    try {
      return jsonDecode(rawJson) as Map<String, dynamic>;
    } catch (_) {
      throw const JamendoApiException('Received malformed data from Jamendo.');
    }
  }
}

class JamendoApiException implements Exception {
  const JamendoApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

