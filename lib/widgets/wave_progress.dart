import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class WaveProgressBar extends StatefulWidget {
  const WaveProgressBar({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
    this.amplitude = 2.8,
    this.frequency = 0.08,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;
  final double amplitude;
  final double frequency;

  @override
  State<WaveProgressBar> createState() => _WaveProgressBarState();
}

class _WaveProgressBarState extends State<WaveProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double? _dragProgress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Duration safeDuration = widget.duration <= Duration.zero
        ? const Duration(seconds: 1)
        : widget.duration;

    final double playbackProgress = _dragProgress ??
        (widget.position.inMilliseconds / safeDuration.inMilliseconds)
            .clamp(0.0, 1.0);

    return GestureDetector(
      onTapDown: (TapDownDetails details) => _seekAt(details.localPosition.dx),
      onHorizontalDragStart: (DragStartDetails details) =>
          _seekAt(details.localPosition.dx),
      onHorizontalDragUpdate: (DragUpdateDetails details) =>
          _seekAt(details.localPosition.dx),
      onHorizontalDragEnd: (_) => setState(() => _dragProgress = null),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          return SizedBox(
            height: 42,
            child: CustomPaint(
              painter: _WavePainter(
                progress: playbackProgress,
                phase: _controller.value * 2 * math.pi,
                amplitude: widget.amplitude,
                frequency: widget.frequency,
              ),
              child: const SizedBox.expand(),
            ),
          );
        },
      ),
    );
  }

  void _seekAt(double dx) {
    final RenderBox box = context.findRenderObject()! as RenderBox;
    final double width = box.size.width;
    if (width <= 0) {
      return;
    }

    final double progress = (dx / width).clamp(0.0, 1.0);
    setState(() => _dragProgress = progress);

    final int targetMs = (widget.duration.inMilliseconds * progress).round();
    widget.onSeek(Duration(milliseconds: targetMs));
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter({
    required this.progress,
    required this.phase,
    required this.amplitude,
    required this.frequency,
  });

  final double progress;
  final double phase;
  final double amplitude;
  final double frequency;

  @override
  void paint(Canvas canvas, Size size) {
    final double centerY = size.height / 2;

    final Path wavePath = Path();
    for (double x = 0; x <= size.width; x += 1.4) {
      final double y = centerY + amplitude * math.sin((x * frequency) + phase);
      if (x == 0) {
        wavePath.moveTo(x, y);
      } else {
        wavePath.lineTo(x, y);
      }
    }

    final Paint basePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x48FFFFFF);

    canvas.drawPath(wavePath, basePaint);

    final double progressX = size.width * progress;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, progressX, size.height));
    final Paint activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..shader = AppColors.accentGradient
          .createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(wavePath, activePaint);
    canvas.restore();

    final Paint thumbGlow = Paint()
      ..color = AppColors.neonBlue.withValues(alpha: 0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    final Paint thumb = Paint()..color = AppColors.neonBlue;

    canvas.drawCircle(Offset(progressX, centerY), 6, thumbGlow);
    canvas.drawCircle(Offset(progressX, centerY), 4.3, thumb);
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.phase != phase ||
        oldDelegate.amplitude != amplitude ||
        oldDelegate.frequency != frequency;
  }
}

