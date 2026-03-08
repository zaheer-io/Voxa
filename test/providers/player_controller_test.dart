import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:voxa_stream/models/track.dart';
import 'package:voxa_stream/providers/player_controller.dart';

void main() {
  group('PlayerController', () {
    late _FakeAudioEngine engine;
    late PlayerController controller;

    setUp(() {
      engine = _FakeAudioEngine();
      controller = PlayerController(engine);
    });

    tearDown(() {
      controller.dispose();
      engine.closeStreams();
    });

    test('initializes queue and starts playback', () async {
      final List<Track> queue = _queue();

      await controller.startQueue(queue, startIndex: 1);

      expect(engine.setQueueCalls, 1);
      expect(engine.playCalls, 1);
      expect(controller.state.queue, queue);
      expect(controller.state.currentIndex, 1);

      engine.playingController.add(true);
      await Future<void>.delayed(Duration.zero);

      expect(controller.state.isPlaying, isTrue);
    });

    test('toggles play and pause', () async {
      engine.playingController.add(true);
      await Future<void>.delayed(Duration.zero);

      await controller.togglePlayPause();
      expect(engine.pauseCalls, 1);

      engine.playingController.add(false);
      await Future<void>.delayed(Duration.zero);

      await controller.togglePlayPause();
      expect(engine.playCalls, 1);
    });

    test('seek updates engine and controller state', () async {
      await controller.startQueue(_queue(), startIndex: 0);

      await controller.seek(const Duration(seconds: 12));

      expect(engine.seekCalls, 1);
      expect(engine.lastSeekPosition, const Duration(seconds: 12));
      expect(controller.state.position, const Duration(seconds: 12));
    });

    test('next and previous obey bounds and transitions', () async {
      await controller.startQueue(_queue(), startIndex: 0);

      await controller.playPrevious();
      expect(engine.seekToIndexCalls, 0);

      await controller.playNext();
      expect(engine.seekToIndexCalls, 1);
      expect(engine.lastSeekToIndex, 1);
      expect(controller.state.currentIndex, 1);

      engine.positionController.add(const Duration(seconds: 4));
      await Future<void>.delayed(Duration.zero);
      await controller.playPrevious();

      expect(engine.seekCalls, 1);
      expect(engine.lastSeekPosition, Duration.zero);
      expect(engine.seekToIndexCalls, 1);
    });
  });
}

class _FakeAudioEngine implements AudioEngine {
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

  int setQueueCalls = 0;
  int playCalls = 0;
  int pauseCalls = 0;
  int seekCalls = 0;
  int seekToIndexCalls = 0;
  Duration? lastSeekPosition;
  int? lastSeekToIndex;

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
  Future<void> pause() async {
    pauseCalls += 1;
  }

  @override
  Future<void> play() async {
    playCalls += 1;
  }

  @override
  Future<void> seek(Duration position) async {
    seekCalls += 1;
    lastSeekPosition = position;
  }

  @override
  Future<void> seekToIndex(int index) async {
    seekToIndexCalls += 1;
    lastSeekToIndex = index;
    indexController.add(index);
  }

  @override
  Future<void> setQueue(List<Track> tracks, {required int initialIndex}) async {
    setQueueCalls += 1;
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

List<Track> _queue() {
  return <Track>[
    const Track(
      id: '1',
      name: 'A',
      artistName: 'Artist A',
      audioUrl: 'https://example.com/1.mp3',
      imageUrl: 'https://example.com/1.jpg',
      durationSec: 180,
    ),
    const Track(
      id: '2',
      name: 'B',
      artistName: 'Artist B',
      audioUrl: 'https://example.com/2.mp3',
      imageUrl: 'https://example.com/2.jpg',
      durationSec: 210,
    ),
  ];
}
