import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../models/track.dart';
import 'glass_card.dart';

class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.heroTag,
    required this.onTap,
  });

  final Track track;
  final String heroTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            Hero(
              tag: heroTag,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 66,
                  height: 66,
                  child: track.hasArtwork
                      ? CachedNetworkImage(
                          imageUrl: track.imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (BuildContext context, String url) => const ColoredBox(
                            color: Color(0x332B3A8A),
                            child: Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (BuildContext context, String url, dynamic error) =>
                              const _ArtworkPlaceholder(),
                        )
                      : const _ArtworkPlaceholder(),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    track.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    track.artistName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Icon(Icons.play_circle_fill_rounded, color: AppColors.neonBlue, size: 30),
          ],
        ),
      ),
    );
  }
}

class _ArtworkPlaceholder extends StatelessWidget {
  const _ArtworkPlaceholder();

  static const String _musicNoteSvg = '''
<svg viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#18D3FF"/>
      <stop offset="1" stop-color="#5B8BFF"/>
    </linearGradient>
  </defs>
  <rect width="64" height="64" rx="14" fill="#1B2154"/>
  <path d="M39 14v22.5a9.5 9.5 0 1 1-3-6.9V21l17-4v15.5a9.5 9.5 0 1 1-3-6.9V18l-11 2.6Z"
        fill="url(#g)"/>
</svg>
''';

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1B2154),
      alignment: Alignment.center,
      child: SvgPicture.string(_musicNoteSvg),
    );
  }
}

