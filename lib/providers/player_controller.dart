import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../models/track.dart';

final audioEngineProvider = Provider<AudioEngine>((Ref ref) {
  final AudioEngine engine = JustAudioEngine();
  ref.onDispose(engine.dispose);
  return engine;
});

final playerControllerProvider =
    StateNotifierProvider<PlayerController, PlayerState>((Ref ref) {
  return PlayerController(ref.watch(audioEngineProvider));
});

enum PlaybackStatus {
  idle,
  loading,
  buffering,
  ready,
  completed,
}

class PlayerState {
  const PlayerState({
    this.queue = const <Track>[],
    this.currentIndex = -1,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.isPlaying = false,
    this.status = PlaybackStatus.idle,
    this.errorMessage,
  });

  final List<Track> queue;
  final int currentIndex;
  final Duration position;
  final Duration duration;
  final bool isPlaying;
  final PlaybackStatus status;
  final String? errorMessage;

  Track? get currentTrack {
    if (currentIndex < 0 || currentIndex >= queue.length) {
      return null;
    }
    return queue[currentIndex];
  }

  bool get hasNext => currentIndex >= 0 && currentIndex < queue.length - 1;

  bool get hasPrevious => currentIndex > 0;

  PlayerState copyWith({
    List<Track>? queue,
    int? currentIndex,
    Duration? position,
    Duration? duration,
    bool? isPlaying,
    PlaybackStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PlayerState(
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      isPlaying: isPlaying ?? this.isPlaying,
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class PlayerController extends StateNotifier<PlayerState> {
  PlayerController(this._audioEngine) : super(const PlayerState()) {
    _positionSubscription = _audioEngine.positionStream.listen(_onPositionChanged);
    _durationSubscription = _audioEngine.durationStream.listen(_onDurationChanged);
    _indexSubscription = _audioEngine.currentIndexStream.listen(_onIndexChanged);
    _playingSubscription = _audioEngine.playingStream.listen((bool isPlaying) {
      state = state.copyWith(isPlaying: isPlaying);
    });
    _statusSubscription = _audioEngine.statusStream.listen((PlaybackStatus status) {
      state = state.copyWith(status: status);
      if (status == PlaybackStatus.completed && state.hasNext) {
        playNext();
      }
    });
  }

  final AudioEngine _audioEngine;

  late final StreamSubscription<Duration> _positionSubscription;
  late final StreamSubscription<Duration?> _durationSubscription;
  late final StreamSubscription<int?> _indexSubscription;
  late final StreamSubscription<bool> _playingSubscription;
  late final StreamSubscription<PlaybackStatus> _statusSubscription;

  Future<void> startQueue(List<Track> tracks, {required int startIndex}) async {
    if (tracks.isEmpty || startIndex < 0 || startIndex >= tracks.length) {
      return;
    }

    final bool shouldReplaceQueue = !_isSameQueue(state.queue, tracks);

    state = state.copyWith(
      queue: tracks,
      currentIndex: startIndex,
      position: Duration.zero,
      duration: tracks[startIndex].duration,
      clearError: true,
    );

    try {
      if (shouldReplaceQueue) {
        await _audioEngine.setQueue(tracks, initialIndex: startIndex);
      } else {
        await _audioEngine.seekToIndex(startIndex);
      }
      await _audioEngine.play();
    } catch (_) {
      state = state.copyWith(errorMessage: 'Unable to play this track right now.');
    }
  }

  Future<void> togglePlayPause() async {
    try {
      if (state.isPlaying) {
        await _audioEngine.pause();
      } else {
        await _audioEngine.play();
      }
    } catch (_) {
      state = state.copyWith(errorMessage: 'Playback action failed.');
    }
  }

  Future<void> seek(Duration position) async {
    try {
      await _audioEngine.seek(position);
      state = state.copyWith(position: position);
    } catch (_) {
      state = state.copyWith(errorMessage: 'Unable to seek the track.');
    }
  }

  Future<void> playNext() async {
    if (!state.hasNext) {
      return;
    }

    final int nextIndex = state.currentIndex + 1;
    try {
      await _audioEngine.seekToIndex(nextIndex);
      await _audioEngine.play();
      state = state.copyWith(
        currentIndex: nextIndex,
        position: Duration.zero,
        duration: state.queue[nextIndex].duration,
      );
    } catch (_) {
      state = state.copyWith(errorMessage: 'Unable to skip to next track.');
    }
  }

  Future<void> playPrevious() async {
    if (state.currentIndex < 0) {
      return;
    }

    if (state.position > const Duration(seconds: 3)) {
      await seek(Duration.zero);
      return;
    }

    if (!state.hasPrevious) {
      return;
    }

    final int previousIndex = state.currentIndex - 1;
    try {
      await _audioEngine.seekToIndex(previousIndex);
      await _audioEngine.play();
      state = state.copyWith(
        currentIndex: previousIndex,
        position: Duration.zero,
        duration: state.queue[previousIndex].duration,
      );
    } catch (_) {
      state = state.copyWith(errorMessage: 'Unable to go to previous track.');
    }
  }

  void clearError() {
    if (state.errorMessage == null) {
      return;
    }
    state = state.copyWith(clearError: true);
  }

  void _onPositionChanged(Duration position) {
    final Duration duration = state.duration;
    final Duration clampedPosition =
        duration == Duration.zero || position <= duration ? position : duration;
    state = state.copyWith(position: clampedPosition);
  }

  void _onDurationChanged(Duration? duration) {
    if (duration == null || duration <= Duration.zero) {
      return;
    }
    state = state.copyWith(duration: duration);
  }

  void _onIndexChanged(int? index) {
    if (index == null || index < 0 || index >= state.queue.length) {
      return;
    }

    final Track track = state.queue[index];
    state = state.copyWith(
      currentIndex: index,
      position: Duration.zero,
      duration: track.duration,
    );
  }

  bool _isSameQueue(List<Track> oldQueue, List<Track> newQueue) {
    if (oldQueue.length != newQueue.length) {
      return false;
    }
    for (int i = 0; i < oldQueue.length; i++) {
      if (oldQueue[i].id != newQueue[i].id) {
        return false;
      }
    }
    return true;
  }

  @override
  void dispose() {
    _positionSubscription.cancel();
    _durationSubscription.cancel();
    _indexSubscription.cancel();
    _playingSubscription.cancel();
    _statusSubscription.cancel();
    super.dispose();
  }
}

abstract class AudioEngine {
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<int?> get currentIndexStream;
  Stream<bool> get playingStream;
  Stream<PlaybackStatus> get statusStream;

  Future<void> setQueue(List<Track> tracks, {required int initialIndex});
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> seekToIndex(int index);
  Future<void> dispose();
}

class JustAudioEngine implements AudioEngine {
  JustAudioEngine() : _player = AudioPlayer();

  final AudioPlayer _player;

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<Duration?> get durationStream => _player.durationStream;

  @override
  Stream<int?> get currentIndexStream => _player.currentIndexStream;

  @override
  Stream<bool> get playingStream => _player.playingStream;

  @override
  Stream<PlaybackStatus> get statusStream =>
      _player.processingStateStream.map(_mapState).distinct();

  @override
  Future<void> setQueue(List<Track> tracks, {required int initialIndex}) async {
    final List<AudioSource> sources = tracks
        .map(
          (Track track) => AudioSource.uri(
            Uri.parse(track.audioUrl),
            tag: track.id,
          ),
        )
        .toList(growable: false);

    await _player.setAudioSources(
      sources,
      initialIndex: initialIndex,
      initialPosition: Duration.zero,
    );
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> seekToIndex(int index) => _player.seek(Duration.zero, index: index);

  @override
  Future<void> dispose() => _player.dispose();

  PlaybackStatus _mapState(ProcessingState state) {
    switch (state) {
      case ProcessingState.idle:
        return PlaybackStatus.idle;
      case ProcessingState.loading:
        return PlaybackStatus.loading;
      case ProcessingState.buffering:
        return PlaybackStatus.buffering;
      case ProcessingState.ready:
        return PlaybackStatus.ready;
      case ProcessingState.completed:
        return PlaybackStatus.completed;
    }
  }
}

