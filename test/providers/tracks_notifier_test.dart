import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:voxa_stream/models/track.dart';
import 'package:voxa_stream/providers/tracks_provider.dart';
import 'package:voxa_stream/services/jamendo_api_service.dart';

void main() {
  group('TracksNotifier', () {
    test('loads initial tracks successfully', () async {
      final service = _FakeJamendoService(
        onFetch: (int limit, int offset) async => _buildTracks(offset, limit),
      );

      final notifier = TracksNotifier(service);
      await Future<void>.delayed(Duration.zero);

      expect(notifier.state.isInitialLoading, isFalse);
      expect(notifier.state.tracks, hasLength(20));
      expect(notifier.state.nextOffset, 20);
      expect(notifier.state.errorMessage, isNull);
      expect(service.callCount, 1);
    });

    test('appends tracks on loadMore', () async {
      final service = _FakeJamendoService(
        onFetch: (int limit, int offset) async => _buildTracks(offset, limit),
      );
      final notifier = TracksNotifier(service);
      await Future<void>.delayed(Duration.zero);

      await notifier.loadMore();

      expect(notifier.state.tracks, hasLength(40));
      expect(notifier.state.nextOffset, 40);
      expect(service.callCount, 2);
    });

    test('prevents duplicate loadMore while request is in-flight', () async {
      final Completer<List<Track>> completer = Completer<List<Track>>();
      final service = _FakeJamendoService(
        onFetch: (int limit, int offset) async {
          if (offset == 0) {
            return _buildTracks(offset, limit);
          }
          return completer.future;
        },
      );
      final notifier = TracksNotifier(service);
      await Future<void>.delayed(Duration.zero);

      final Future<void> firstLoad = notifier.loadMore();
      final Future<void> secondLoad = notifier.loadMore();

      expect(service.callCount, 2);

      completer.complete(_buildTracks(20, 20));
      await Future.wait(<Future<void>>[firstLoad, secondLoad]);

      expect(notifier.state.tracks, hasLength(40));
      expect(service.callCount, 2);
    });

    test('sets recoverable error state when fetch fails', () async {
      final service = _FakeJamendoService(
        onFetch: (int limit, int offset) async {
          if (offset == 0) {
            throw const JamendoApiException('network down');
          }
          return <Track>[];
        },
      );

      final notifier = TracksNotifier(service);
      await Future<void>.delayed(Duration.zero);

      expect(notifier.state.isInitialLoading, isFalse);
      expect(notifier.state.errorMessage, contains('network down'));
    });
  });
}

class _FakeJamendoService implements JamendoApiService {
  _FakeJamendoService({required this.onFetch});

  final Future<List<Track>> Function(int limit, int offset) onFetch;
  int callCount = 0;

  @override
  Future<List<Track>> fetchTracks({required int limit, required int offset}) {
    callCount += 1;
    return onFetch(limit, offset);
  }
}

List<Track> _buildTracks(int offset, int count) {
  return List<Track>.generate(count, (int index) {
    final int id = offset + index;
    return Track(
      id: '$id',
      name: 'Track $id',
      artistName: 'Artist $id',
      audioUrl: 'https://example.com/$id.mp3',
      imageUrl: 'https://example.com/$id.jpg',
      durationSec: 120,
    );
  });
}
