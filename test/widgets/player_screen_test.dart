import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voxa_stream/models/track.dart';
import 'package:voxa_stream/providers/player_controller.dart';
import 'package:voxa_stream/screens/player_screen.dart';

void main() {
  group('PlayerScreen', () {
    testWidgets('play button triggers controller action and icon reflects state',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final _WidgetFakeAudioEngine engine = _WidgetFakeAudioEngine();
      final PlayerController controller = PlayerController(engine);

      await controller.startQueue(<Track>[
        const Track(
          id: '1',
          name: 'Aurora Drive',
          artistName: 'Pulse',
          audioUrl: 'https://example.com/1.mp3',
          imageUrl: '',
          durationSec: 200,
        ),
      ], startIndex: 0);

      engine.playCalls = 0;
      engine.playingController.add(false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            playerControllerProvider.overrideWith((Ref ref) => controller),
          ],
          child: const MaterialApp(home: PlayerScreen()),
        ),
      );
      await tester.pump();

      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

      await tester.ensureVisible(find.byIcon(Icons.play_arrow_rounded));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pump();

      expect(engine.playCalls, greaterThanOrEqualTo(1));

      engine.playingController.add(true);
      await tester.pump();

      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 700));
      engine.closeStreams();
    });
  });
}

class _WidgetFakeAudioEngine implements AudioEngine {
  final StreamController<Duration> positionController =
      StreamController<Duration>.broadcast();
  final StreamController<Duration?> durationController =
      StreamController<Duration?>.broadcast();
  final StreamController<int?> indexController =
      StreamController<int?>.broadcast();
  final StreamController<bool> playingController =
      StreamController<bool>.broadcast();
  final StreamController<PlaybackStatus> statusController =
      StreamController<PlaybackStatus>.broadcast();

  int playCalls = 0;

  @override
  Stream<int?> get currentIndexStream => indexController.stream;

  @override
  Stream<Duration?> get durationStream => durationController.stream;

  @override
  Stream<bool> get playingStream => playingController.stream;

  @override
  Stream<Duration> get positionStream => positionController.stream;

  @override
  Stream<PlaybackStatus> get statusStream => statusController.stream;

  @override
  Future<void> dispose() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> play() async {
    playCalls += 1;
  }

  @override
  Future<void> seek(Duration position) async {}

  @override
  Future<void> seekToIndex(int index) async {
    indexController.add(index);
  }

  @override
  Future<void> setQueue(List<Track> tracks, {required int initialIndex}) async {
    indexController.add(initialIndex);
    durationController.add(tracks[initialIndex].duration);
  }

  void closeStreams() {
    positionController.close();
    durationController.close();
    indexController.close();
    playingController.close();
    statusController.close();
  }
}
