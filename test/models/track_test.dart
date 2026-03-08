import 'package:flutter_test/flutter_test.dart';
import 'package:voxa_stream/models/track.dart';

void main() {
  group('Track.fromJson', () {
    test('parses complete payload', () {
      final Track track = Track.fromJson(<String, dynamic>{
        'id': 12,
        'name': 'Midnight Echo',
        'artist_name': 'Nova',
        'audio': 'https://example.com/audio.mp3',
        'image': 'https://example.com/image.jpg',
        'duration': '240',
      });

      expect(track.id, '12');
      expect(track.name, 'Midnight Echo');
      expect(track.artistName, 'Nova');
      expect(track.audioUrl, 'https://example.com/audio.mp3');
      expect(track.imageUrl, 'https://example.com/image.jpg');
      expect(track.durationSec, 240);
    });

    test('uses fallbacks for missing fields', () {
      final Track track = Track.fromJson(<String, dynamic>{
        'id': null,
        'name': null,
        'artist_name': '',
        'audio': null,
        'image': null,
        'duration': 'invalid',
      });

      expect(track.id, isNotEmpty);
      expect(track.name, 'Unknown title');
      expect(track.artistName, 'Unknown artist');
      expect(track.audioUrl, '');
      expect(track.imageUrl, '');
      expect(track.durationSec, 0);
    });
  });
}
