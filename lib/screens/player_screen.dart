import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/ui_constants.dart';
import '../core/formatters/duration_formatter.dart';
import '../models/track.dart';
import '../providers/player_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/player_controls.dart';
import '../widgets/wave_progress.dart';

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PlayerState playerState = ref.watch(playerControllerProvider);
    final PlayerController controller = ref.read(playerControllerProvider.notifier);
    final Track? track = playerState.currentTrack;

    if (track == null) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: UiConstants.screenPadding),
              child: _EmptyPlayer(
                onBack: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ),
      );
    }

    final Duration safeDuration =
        playerState.duration <= Duration.zero ? track.duration : playerState.duration;
    final Duration remaining = _remainingDuration(safeDuration, playerState.position);

    final List<_LyricLine> lyrics = _buildLyrics(track, safeDuration);
    final int activeLyricIndex = _activeLyricIndex(lyrics, playerState.position);
    final List<_QueueSuggestion> suggestions = _buildSuggestions(playerState);

    return Scaffold(
      body: GestureDetector(
        onVerticalDragEnd: (DragEndDetails details) {
          final double velocity = details.primaryVelocity ?? 0;
          if (velocity > 420) {
            Navigator.of(context).maybePop();
          }
        },
        child: Container(
          decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
          child: SafeArea(
            child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: UiConstants.screenPadding),
            child: Column(
              children: <Widget>[
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                    ),
                    Expanded(
                      child: Column(
                        children: <Widget>[
                          Text(
                            'PLAYING FROM JAMENDO',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  letterSpacing: 1.1,
                                  color: AppColors.textSecondary,
                                ),
                          ),
                          Text(
                            track.artistName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: playerState.errorMessage == null
                          ? null
                          : controller.clearError,
                      icon: Icon(
                        playerState.errorMessage == null
                            ? Icons.queue_music_rounded
                            : Icons.warning_amber_rounded,
                        color: playerState.errorMessage == null
                            ? AppColors.neonBlue
                            : Colors.orangeAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Hero(
                          tag: _heroTagFor(track.id),
                          child: GlassCard(
                            borderRadius: UiConstants.artworkRadius,
                            padding: EdgeInsets.zero,
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(UiConstants.artworkRadius),
                                child: _Artwork(track: track),
                              ),
                            ),
                          ),
                        ).animate().scale(duration: 360.ms, curve: Curves.easeOutCubic),
                        const SizedBox(height: 22),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    track.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    track.artistName,
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                          color: AppColors.textSecondary,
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
                              child: const Icon(Icons.favorite_border_rounded),
                            ),
                          ],
                        ).animate().fadeIn(duration: 300.ms),
                        const SizedBox(height: 20),
                        GlassCard(
                          child: Column(
                            children: <Widget>[
                              WaveProgressBar(
                                position: playerState.position,
                                duration: safeDuration,
                                onSeek: controller.seek,
                                amplitude: 2.4,
                                frequency: 0.09,
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  Text(
                                    DurationFormatter.mmSs(playerState.position),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: AppColors.textSecondary),
                                  ),
                                  Text(
                                    DurationFormatter.mmSs(safeDuration),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: AppColors.textSecondary),
                                  ),
                                  Text(
                                    '-${DurationFormatter.mmSs(remaining)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ).animate().fadeIn(duration: 400.ms),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            const Icon(Icons.shuffle_rounded, color: AppColors.textSecondary),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: PlayerControls(
                                  isPlaying: playerState.isPlaying,
                                  isNextEnabled: playerState.hasNext,
                                  isPreviousEnabled: playerState.hasPrevious ||
                                      playerState.position > const Duration(seconds: 3),
                                  onPrevious: controller.playPrevious,
                                  onPlayPause: controller.togglePlayPause,
                                  onNext: controller.playNext,
                                ),
                              ),
                            ),
                            const Icon(Icons.repeat_rounded, color: AppColors.textSecondary),
                          ],
                        ).animate().fadeIn(duration: 460.ms).slideY(begin: 0.05, end: 0),
                        if (playerState.status == PlaybackStatus.loading ||
                            playerState.status == PlaybackStatus.buffering) ...<Widget>[
                          const SizedBox(height: 12),
                          const LinearProgressIndicator(minHeight: 2.5),
                        ],
                        if (playerState.errorMessage != null) ...<Widget>[
                          const SizedBox(height: 10),
                          Text(
                            playerState.errorMessage!,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Colors.orangeAccent,
                                ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        _LyricsCard(
                          lines: lyrics,
                          activeIndex: activeLyricIndex,
                        ).animate().fadeIn(duration: 550.ms),
                        const SizedBox(height: 18),
                        if (suggestions.isNotEmpty)
                          _SuggestionsCard(
                            suggestions: suggestions,
                            onSelect: (int index) {
                              controller.startQueue(
                                playerState.queue,
                                startIndex: index,
                              );
                            },
                          ).animate().fadeIn(duration: 620.ms),
                        const SizedBox(height: 22),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }

  static String _heroTagFor(String trackId) => 'track-artwork-$trackId';

  static Duration _remainingDuration(Duration total, Duration position) {
    if (position >= total) {
      return Duration.zero;
    }
    return total - position;
  }

  static List<_QueueSuggestion> _buildSuggestions(PlayerState state) {
    final List<_QueueSuggestion> items = <_QueueSuggestion>[];
    for (int index = 0; index < state.queue.length; index++) {
      if (index == state.currentIndex) {
        continue;
      }
      items.add(_QueueSuggestion(track: state.queue[index], index: index));
    }
    return items.take(8).toList(growable: false);
  }

  static List<_LyricLine> _buildLyrics(Track track, Duration duration) {
    final List<String> templates = <String>[
      '{track}, drifting through the city lights',
      '{artist} paints the night in silver lines',
      'Every beat keeps us moving in time',
      'Hands up high while the skyline shines',
      'Turn it up and let the pressure fade',
      'No looking back, just ride the bass',
      'Echoes rise and the room ignites',
      'One more chorus for the endless drive',
    ];

    final int totalSeconds = math.max(duration.inSeconds, 160);
    final int stepSeconds =
        (totalSeconds / templates.length).round().clamp(8, 36).toInt();

    return List<_LyricLine>.generate(templates.length, (int index) {
      return _LyricLine(
        timestamp: Duration(seconds: index * stepSeconds),
        text: templates[index]
            .replaceAll('{track}', track.name)
            .replaceAll('{artist}', track.artistName),
      );
    }, growable: false);
  }

  static int _activeLyricIndex(List<_LyricLine> lines, Duration position) {
    if (lines.isEmpty) {
      return -1;
    }

    int activeIndex = 0;
    for (int i = 0; i < lines.length; i++) {
      if (position >= lines[i].timestamp) {
        activeIndex = i;
      } else {
        break;
      }
    }
    return activeIndex;
  }
}

class _LyricsCard extends StatelessWidget {
  const _LyricsCard({required this.lines, required this.activeIndex});

  final List<_LyricLine> lines;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'Lyrics',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              Text(
                'Auto sync preview',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 176,
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              itemCount: lines.length,
              itemBuilder: (BuildContext context, int index) {
                final _LyricLine line = lines[index];
                final bool isActive = index == activeIndex;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    '${DurationFormatter.mmSs(line.timestamp)}  ${line.text}',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: isActive
                              ? AppColors.textPrimary
                              : AppColors.textSecondary.withValues(alpha: 0.82),
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                        ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionsCard extends StatelessWidget {
  const _SuggestionsCard({required this.suggestions, required this.onSelect});

  final List<_QueueSuggestion> suggestions;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Suggested Next',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 126,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemBuilder: (BuildContext context, int index) {
                final _QueueSuggestion suggestion = suggestions[index];
                return SizedBox(
                  width: 124,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onSelect(suggestion.index),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 124,
                            height: 82,
                            child: _Artwork(track: suggestion.track),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                suggestion.track.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                            const Icon(
                              Icons.play_circle_fill_rounded,
                              size: 18,
                              color: AppColors.neonBlue,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(width: 12),
              itemCount: suggestions.length,
            ),
          ),
        ],
      ),
    );
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.track});

  final Track track;

  @override
  Widget build(BuildContext context) {
    if (!track.hasArtwork) {
      return const _FallbackArtwork();
    }

    return CachedNetworkImage(
      imageUrl: track.imageUrl,
      fit: BoxFit.cover,
      placeholder: (BuildContext context, String url) => const ColoredBox(
        color: Color(0x332B3A8A),
        child: Center(
          child: CircularProgressIndicator(strokeWidth: 2.4),
        ),
      ),
      errorWidget: (BuildContext context, String url, dynamic error) =>
          const _FallbackArtwork(),
    );
  }
}

class _EmptyPlayer extends StatelessWidget {
  const _EmptyPlayer({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GlassCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.music_off_rounded, size: 40, color: AppColors.neonBlue),
            const SizedBox(height: 12),
            Text(
              'No track selected.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: onBack,
              child: const Text('Back to Home'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FallbackArtwork extends StatelessWidget {
  const _FallbackArtwork();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF121212),
      child: Center(
        child: Icon(
          Icons.music_note_rounded,
          size: 88,
          color: AppColors.neonBlue,
        ),
      ),
    );
  }
}

class _LyricLine {
  const _LyricLine({required this.timestamp, required this.text});

  final Duration timestamp;
  final String text;
}

class _QueueSuggestion {
  const _QueueSuggestion({required this.track, required this.index});

  final Track track;
  final int index;
}
