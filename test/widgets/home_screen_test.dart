import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer/shimmer.dart';
import 'package:voxa_stream/models/track.dart';
import 'package:voxa_stream/providers/player_controller.dart';
import 'package:voxa_stream/providers/tracks_provider.dart';
import 'package:voxa_stream/screens/home_screen.dart';
import 'package:voxa_stream/services/jamendo_api_service.dart';

void main() {
  group('HomeScreen', () {
    testWidgets('shows shimmer while loading', (WidgetTester tester) async {
      final notifier = _TestTracksNotifier(const TracksState(
        isInitialLoading: true,
        tracks: <Track>[],
      ));

      await tester.pumpWidget(_buildHome(notifier));

      expect(find.byType(Shimmer), findsWidgets);
      expect(find.text('Voxa'), findsOneWidget);

      await _disposeWidgetTree(tester);
    });

    testWidgets('renders track tiles when loaded', (WidgetTester tester) async {
      final notifier = _TestTracksNotifier(TracksState(
        isInitialLoading: false,
        tracks: <Track>[
          const Track(
            id: '1',
            name: 'City Lights',
            artistName: 'Astra',
            audioUrl: 'https://example.com/1.mp3',
            imageUrl: '',
            durationSec: 180,
          ),
        ],
      ));

      await tester.pumpWidget(_buildHome(notifier));
      await tester.pump();

      expect(find.text('City Lights'), findsWidgets);
      expect(find.text('Astra'), findsWidgets);

      await _disposeWidgetTree(tester);
    });

    testWidgets('shows retry UI on error and triggers reload',
        (WidgetTester tester) async {
      final notifier = _TestTracksNotifier(const TracksState(
        isInitialLoading: false,
        tracks: <Track>[],
        errorMessage: 'something went wrong',
      ));

      await tester.pumpWidget(_buildHome(notifier));

      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(notifier.reloadCalls, greaterThanOrEqualTo(1));

      await _disposeWidgetTree(tester);
    });
  });
}

Future<void> _disposeWidgetTree(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 700));
}

Widget _buildHome(_TestTracksNotifier notifier) {
  return ProviderScope(
    overrides: <Override>[
      tracksProvider.overrideWith((Ref ref) => notifier),
      audioEngineProvider.overrideWith((Ref ref) => _NoopAudioEngine()),
    ],
    child: const MaterialApp(home: HomeScreen()),
  );
}

class _TestTracksNotifier extends TracksNotifier {
  _TestTracksNotifier(TracksState state) : super(_NoopJamendoService()) {
    this.state = state;
  }

  int reloadCalls = 0;

  @override
  Future<void> loadInitial() async {
    reloadCalls += 1;
  }

  @override
  Future<void> loadMore() async {}
}

class _NoopJamendoService implements JamendoApiService {
  @override
  Future<List<Track>> fetchTracks({required int limit, required int offset}) async {
    return <Track>[];
  }
}

class _NoopAudioEngine implements AudioEngine {
  final StreamController<Duration> _positionController =
      StreamController<Duration>.broadcast();
  final StreamController<Duration?> _durationController =
      StreamController<Duration?>.broadcast();
  final StreamController<int?> _indexController =
      StreamController<int?>.broadcast();
  final StreamController<bool> _playingController =
      StreamController<bool>.broadcast();
  final StreamController<PlaybackStatus> _statusController =
      StreamController<PlaybackStatus>.broadcast();

  @override
  Stream<int?> get currentIndexStream => _indexController.stream;

  @override
  Stream<Duration?> get durationStream => _durationController.stream;

  @override
  Stream<bool> get playingStream => _playingController.stream;

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  Stream<PlaybackStatus> get statusStream => _statusController.stream;

  @override
  Future<void> pause() async {}

  @override
  Future<void> play() async {}

  @override
  Future<void> seek(Duration position) async {}

  @override
  Future<void> seekToIndex(int index) async {}

  @override
  Future<void> setQueue(List<Track> tracks, {required int initialIndex}) async {}

  @override
  Future<void> dispose() async {
    await _positionController.close();
    await _durationController.close();
    await _indexController.close();
    await _playingController.close();
    await _statusController.close();
  }
}
