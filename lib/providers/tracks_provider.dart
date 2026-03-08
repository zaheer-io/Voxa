import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';
import '../models/track.dart';
import '../services/jamendo_api_service.dart';

final httpClientProvider = Provider<http.Client>((Ref ref) {
  final http.Client client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final jamendoApiServiceProvider = Provider<JamendoApiService>((Ref ref) {
  return JamendoApiServiceImpl(client: ref.watch(httpClientProvider));
});

final tracksProvider = StateNotifierProvider<TracksNotifier, TracksState>((Ref ref) {
  return TracksNotifier(ref.watch(jamendoApiServiceProvider));
});

class TracksState {
  const TracksState({
    this.tracks = const <Track>[],
    this.isInitialLoading = true,
    this.isLoadingMore = false,
    this.errorMessage,
    this.hasMore = true,
    this.nextOffset = 0,
  });

  final List<Track> tracks;
  final bool isInitialLoading;
  final bool isLoadingMore;
  final String? errorMessage;
  final bool hasMore;
  final int nextOffset;

  TracksState copyWith({
    List<Track>? tracks,
    bool? isInitialLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
    bool? hasMore,
    int? nextOffset,
  }) {
    return TracksState(
      tracks: tracks ?? this.tracks,
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      hasMore: hasMore ?? this.hasMore,
      nextOffset: nextOffset ?? this.nextOffset,
    );
  }
}

class TracksNotifier extends StateNotifier<TracksState> {
  TracksNotifier(this._service) : super(const TracksState()) {
    loadInitial();
  }

  final JamendoApiService _service;

  Future<void> loadInitial() async {
    state = state.copyWith(
      isInitialLoading: true,
      isLoadingMore: false,
      clearError: true,
      tracks: <Track>[],
      nextOffset: 0,
      hasMore: true,
    );

    try {
      final List<Track> tracks = await _service.fetchTracks(
        limit: AppConstants.pageSize,
        offset: 0,
      );

      state = state.copyWith(
        tracks: tracks,
        isInitialLoading: false,
        hasMore: tracks.length >= AppConstants.pageSize,
        nextOffset: tracks.length,
      );
    } catch (error) {
      state = state.copyWith(
        isInitialLoading: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isInitialLoading || state.isLoadingMore || !state.hasMore) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, clearError: true);

    try {
      final List<Track> moreTracks = await _service.fetchTracks(
        limit: AppConstants.pageSize,
        offset: state.nextOffset,
      );

      state = state.copyWith(
        tracks: <Track>[...state.tracks, ...moreTracks],
        isLoadingMore: false,
        hasMore: moreTracks.length >= AppConstants.pageSize,
        nextOffset: state.nextOffset + moreTracks.length,
      );
    } catch (error) {
      state = state.copyWith(
        isLoadingMore: false,
        errorMessage: error.toString(),
      );
    }
  }
}

