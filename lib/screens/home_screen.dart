import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';

import '../constants/ui_constants.dart';
import '../core/formatters/duration_formatter.dart';
import '../models/track.dart';
import '../providers/player_controller.dart';
import '../providers/tracks_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/track_tile.dart';
import 'player_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final ScrollController _scrollController;
  TextEditingController? _searchController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TracksState tracksState = ref.watch(tracksProvider);
    final PlayerState playerState = ref.watch(playerControllerProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Stack(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: UiConstants.screenPadding,
                ),
                child: _buildBody(context, tracksState, playerState),
              ),
              if (playerState.currentTrack != null)
                Positioned(
                  left: UiConstants.screenPadding,
                  right: UiConstants.screenPadding,
                  bottom: 14,
                  child: _MiniPlayerBar(
                    state: playerState,
                    onOpenPlayer: _openPlayerOverlay,
                    onTogglePlay: ref
                        .read(playerControllerProvider.notifier)
                        .togglePlayPause,
                  ).animate().fadeIn(duration: 240.ms).slideY(begin: 0.25, end: 0),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    TracksState tracksState,
    PlayerState playerState,
  ) {
    if (tracksState.errorMessage != null && tracksState.tracks.isEmpty) {
      return _buildErrorState(context, tracksState.errorMessage!);
    }

    final List<MapEntry<int, Track>> filteredTracks =
        _filteredEntries(tracksState.tracks);
    final List<MapEntry<int, Track>> quickPicks =
        filteredTracks.take(6).toList(growable: false);
    final List<MapEntry<int, Track>> suggestions =
        filteredTracks.skip(2).take(8).toList(growable: false);

    return RefreshIndicator(
      onRefresh: () => ref.read(tracksProvider.notifier).loadInitial(),
      color: AppColors.neonBlue,
      child: ListView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.only(
          bottom: playerState.currentTrack == null ? 16 : 128,
        ),
        children: <Widget>[
          _HomeHeader(
            greeting: _greetingForNow(),
            onOpenSettings: _openSettings,
          ),
          const SizedBox(height: 12),
          _SearchBar(
            controller: _safeSearchController,
            onChanged: (String value) {
              setState(() {
                _searchQuery = value.trim();
              });
            },
          ),
          const SizedBox(height: 18),
          if (tracksState.isInitialLoading && tracksState.tracks.isEmpty) ...<Widget>[
            const _ShimmerQuickPicks(),
            const SizedBox(height: 20),
            const _SectionTitle(title: 'Popular on Voxa'),
            const SizedBox(height: 12),
            const _ShimmerTrackList(),
          ] else if (filteredTracks.isEmpty) ...<Widget>[
            const _NoResultsView(),
          ] else ...<Widget>[
            if (quickPicks.isNotEmpty) ...<Widget>[
              const _SectionTitle(title: 'Quick Picks'),
              const SizedBox(height: 12),
              _QuickPicksGrid(
                tracks: quickPicks,
                onTrackTap: _openPlayer,
              ),
              const SizedBox(height: 22),
            ],
            if (suggestions.isNotEmpty) ...<Widget>[
              const _SectionTitle(title: 'Suggested For You'),
              const SizedBox(height: 12),
              SizedBox(
                height: 168,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemBuilder: (BuildContext context, int index) {
                    final MapEntry<int, Track> entry = suggestions[index];
                    return _SuggestionCard(
                      track: entry.value,
                      heroTag: _heroTagFor(entry.value.id),
                      onTap: () => _openPlayer(entry.key),
                    );
                  },
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(width: 12),
                  itemCount: suggestions.length,
                ),
              ),
              const SizedBox(height: 22),
            ],
            const _SectionTitle(title: 'Popular on Voxa'),
            const SizedBox(height: 8),
            ...filteredTracks.map((MapEntry<int, Track> entry) {
              return TrackTile(
                track: entry.value,
                heroTag: _heroTagFor(entry.value.id),
                onTap: () => _openPlayer(entry.key),
              ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.02, end: 0);
            }),
            _ListFooter(state: tracksState),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.cloud_off_rounded, size: 42, color: AppColors.neonBlue),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.read(tracksProvider.notifier).loadInitial(),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openPlayer(int trackIndex) async {
    final TracksState tracksState = ref.read(tracksProvider);
    if (trackIndex < 0 || trackIndex >= tracksState.tracks.length) {
      return;
    }

    final PlayerController player = ref.read(playerControllerProvider.notifier);
    await player.startQueue(tracksState.tracks, startIndex: trackIndex);

    final String? errorMessage = ref.read(playerControllerProvider).errorMessage;
    if (!mounted) {
      return;
    }

    if (errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
      );
      player.clearError();
      return;
    }

    await _openPlayerOverlay();
  }

  Future<void> _openPlayerOverlay() {
    return Navigator.of(context).push(_buildPlayerRoute());
  }

  Future<void> _openSettings() {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const SettingsScreen(),
      ),
    );
  }

  Route<void> _buildPlayerRoute() {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 360),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
      ) {
        return const PlayerScreen();
      },
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget child,
      ) {
        final CurvedAnimation curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }

  List<MapEntry<int, Track>> _filteredEntries(List<Track> tracks) {
    if (_searchQuery.isEmpty) {
      return tracks.asMap().entries.toList(growable: false);
    }

    final String query = _searchQuery.toLowerCase();
    return tracks.asMap().entries.where((MapEntry<int, Track> entry) {
      final Track track = entry.value;
      return track.name.toLowerCase().contains(query) ||
          track.artistName.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }

    final double threshold = _scrollController.position.maxScrollExtent - 280;
    if (_scrollController.position.pixels >= threshold) {
      ref.read(tracksProvider.notifier).loadMore();
    }
  }

  static String _heroTagFor(String trackId) => 'track-artwork-$trackId';

  TextEditingController get _safeSearchController {
    return _searchController ??= TextEditingController(text: _searchQuery);
  }

  String _greetingForNow() {
    final int hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good morning';
    }
    if (hour < 18) {
      return 'Good afternoon';
    }
    return 'Good evening';
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.greeting, required this.onOpenSettings});

  final String greeting;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                greeting,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                'Voxa',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0x4DFFFFFF)),
            color: const Color(0x22FFFFFF),
          ),
          child: IconButton(
            onPressed: onOpenSettings,
            icon: const Icon(Icons.settings_rounded),
          ),
        ),
      ],
    ).animate().fadeIn(duration: 320.ms).slideY(begin: -0.12, end: 0);
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: Theme.of(context).textTheme.bodyMedium,
        decoration: const InputDecoration(
          icon: Icon(Icons.search_rounded),
          hintText: 'Search tracks or artists',
          border: InputBorder.none,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class _QuickPicksGrid extends StatelessWidget {
  const _QuickPicksGrid({required this.tracks, required this.onTrackTap});

  final List<MapEntry<int, Track>> tracks;
  final ValueChanged<int> onTrackTap;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 2.7,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: tracks.length,
      itemBuilder: (BuildContext context, int index) {
        final MapEntry<int, Track> entry = tracks[index];
        final Track track = entry.value;
        return GlassCard(
          padding: const EdgeInsets.all(8),
          onTap: () => onTrackTap(entry.key),
          child: Row(
            children: <Widget>[
              _ArtworkThumb(track: track, size: 48),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  track.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.track,
    required this.heroTag,
    required this.onTap,
  });

  final Track track;
  final String heroTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Hero(
              tag: heroTag,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 112,
                  height: 92,
                  child: _ArtworkThumb(track: track, size: 92),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              track.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 3),
            Text(
              track.artistName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniPlayerBar extends StatelessWidget {
  const _MiniPlayerBar({
    required this.state,
    required this.onOpenPlayer,
    required this.onTogglePlay,
  });

  final PlayerState state;
  final VoidCallback onOpenPlayer;
  final VoidCallback onTogglePlay;

  @override
  Widget build(BuildContext context) {
    final Track track = state.currentTrack!;
    final Duration safeDuration = state.duration <= Duration.zero
        ? track.duration
        : state.duration;
    final double progress = safeDuration.inMilliseconds == 0
        ? 0
        : (state.position.inMilliseconds / safeDuration.inMilliseconds).clamp(0, 1);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onOpenPlayer,
      onVerticalDragEnd: (DragEndDetails details) {
        final double velocity = details.primaryVelocity ?? 0;
        if (velocity < -320) {
          onOpenPlayer();
        }
      },
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        child: Column(
          children: <Widget>[
            Container(
              width: 34,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0x66FFFFFF),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Hero(
                  tag: 'track-artwork-${track.id}',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: SizedBox(
                      width: 46,
                      height: 46,
                      child: _ArtworkThumb(track: track, size: 46),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        track.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${track.artistName} • ${DurationFormatter.mmSs(state.position)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onTogglePlay,
                  icon: Icon(
                    state.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 3,
                value: progress,
                backgroundColor: const Color(0x25FFFFFF),
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.neonBlue),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArtworkThumb extends StatelessWidget {
  const _ArtworkThumb({required this.track, required this.size});

  final Track track;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (!track.hasArtwork) {
      return const _ArtworkFallback();
    }

    return CachedNetworkImage(
      imageUrl: track.imageUrl,
      fit: BoxFit.cover,
      placeholder: (BuildContext context, String url) => const ColoredBox(
        color: Color(0x332B3A8A),
        child: Center(
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      errorWidget: (BuildContext context, String url, dynamic error) =>
          const _ArtworkFallback(),
      memCacheWidth: (size * 2.5).round(),
      memCacheHeight: (size * 2.5).round(),
    );
  }
}

class _ArtworkFallback extends StatelessWidget {
  const _ArtworkFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF121212),
      child: Center(
        child: Icon(Icons.music_note_rounded, color: AppColors.neonBlue),
      ),
    );
  }
}

class _NoResultsView extends StatelessWidget {
  const _NoResultsView();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: GlassCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.search_off_rounded, size: 38, color: AppColors.neonBlue),
            const SizedBox(height: 10),
            Text(
              'No tracks found',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Try searching with another title or artist.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.state});

  final TracksState state;

  @override
  Widget build(BuildContext context) {
    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            state.errorMessage!,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return const SizedBox(height: 16);
  }
}

class _ShimmerQuickPicks extends StatelessWidget {
  const _ShimmerQuickPicks();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0x2D242424),
      highlightColor: const Color(0x66474747),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 2.7,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: 6,
        itemBuilder: (BuildContext context, int index) =>
            const GlassCard(child: SizedBox.expand()),
      ),
    );
  }
}

class _ShimmerTrackList extends StatelessWidget {
  const _ShimmerTrackList();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0x2D242424),
      highlightColor: const Color(0x66474747),
      child: Column(
        children: List<Widget>.generate(5, (int index) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: GlassCard(
              child: SizedBox(height: 66),
            ),
          );
        }),
      ),
    );
  }
}
