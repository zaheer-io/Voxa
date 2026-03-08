import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'glass_card.dart';

class PlayerControls extends StatelessWidget {
  const PlayerControls({
    super.key,
    required this.isPlaying,
    required this.isNextEnabled,
    required this.isPreviousEnabled,
    required this.onPrevious,
    required this.onPlayPause,
    required this.onNext,
  });

  final bool isPlaying;
  final bool isNextEnabled;
  final bool isPreviousEnabled;
  final VoidCallback onPrevious;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: <Widget>[
          _ActionButton(
            icon: Icons.skip_previous_rounded,
            onPressed: isPreviousEnabled ? onPrevious : null,
          ),
          _PlayPauseButton(
            isPlaying: isPlaying,
            onPressed: onPlayPause,
          ),
          _ActionButton(
            icon: Icons.skip_next_rounded,
            onPressed: isNextEnabled ? onNext : null,
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0x16FFFFFF),
        border: Border.all(color: const Color(0x33FFFFFF)),
      ),
      child: IconButton(
        iconSize: 34,
        color: onPressed == null ? const Color(0x66FFFFFF) : Colors.white,
        onPressed: onPressed,
        icon: Icon(icon),
      ),
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({required this.isPlaying, required this.onPressed});

  final bool isPlaying;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: AppColors.accentGradient,
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(0x66217BFF),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: IconButton(
        iconSize: 42,
        splashRadius: 28,
        onPressed: onPressed,
        icon: Icon(
          isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          color: Colors.black,
        ),
      ),
    );
  }
}

