import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:voxa_stream/services/jamendo_api_service.dart';

void main() {
  group('JamendoApiService', () {
    test('returns parsed track list on success', () async {
      final MockClient client = MockClient((http.Request request) async {
        return http.Response(
          '{"headers":{"status":"success"},"results":[{"id":"1","name":"Track","artist_name":"Artist","audio":"https://a.mp3","image":"https://img.jpg","duration":120}]}',
          200,
        );
      });

      final service = JamendoApiServiceImpl(client: client);

      final tracks = await service.fetchTracks(limit: 20, offset: 0);

      expect(tracks, hasLength(1));
      expect(tracks.first.id, '1');
      expect(tracks.first.audioUrl, 'https://a.mp3');
    });

    test('throws exception for non-200 response', () async {
      final MockClient client = MockClient((http.Request request) async {
        return http.Response('error', 500);
      });

      final service = JamendoApiServiceImpl(client: client);

      expect(
        () => service.fetchTracks(limit: 20, offset: 0),
        throwsA(isA<JamendoApiException>()),
      );
    });

    test('throws exception for malformed JSON', () async {
      final MockClient client = MockClient((http.Request request) async {
        return http.Response('not-json', 200);
      });

      final service = JamendoApiServiceImpl(client: client);

      expect(
        () => service.fetchTracks(limit: 20, offset: 0),
        throwsA(isA<JamendoApiException>()),
      );
    });
  });
}
