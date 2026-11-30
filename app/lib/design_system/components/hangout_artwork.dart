import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens.dart';

/// Deterministic, original vector artwork for local/fixture tracks and albums.
/// Avoids copyrighted album art while keeping artwork visually rich and distinct.
class HangoutArtwork extends StatelessWidget {
  const HangoutArtwork({
    super.key,
    required this.seed,
    this.size = 52,
    this.radius = HangoutRadii.sm,
    this.hasEmbeddedArt = true,
  });

  final String seed;
  final double size;
  final double radius;
  final bool hasEmbeddedArt;

  static const _palettes = <List<Color>>[
    [Color(0xFF4C1D95), Color(0xFFEC4899), Color(0xFF1E1B4B)],
    [Color(0xFF0F172A), Color(0xFF6366F1), Color(0xFF38BDF8)],
    [Color(0xFF3B0764), Color(0xFFA855F7), Color(0xFFF59E0B)],
    [Color(0xFF064E3B), Color(0xFF10B981), Color(0xFF0F172A)],
    [Color(0xFF7C2D12), Color(0xFFF97316), Color(0xFF31102F)],
    [Color(0xFF1E293B), Color(0xFF8B5CF6), Color(0xFF14B8A6)],
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (!hasEmbeddedArt) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: c.borderSubtle),
        ),
        child: Icon(
          Icons.music_note_rounded,
          color: c.textMuted,
          size: size * 0.45,
        ),
      );
    }

    final hash = seed.codeUnits.fold<int>(
      0,
      (acc, e) => (acc * 31 + e) & 0x7fffffff,
    );
    final palette = _palettes[hash % _palettes.length];

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _ArtworkPainter(palette: palette, hash: hash),
        ),
      ),
    );
  }
}

class _ArtworkPainter extends CustomPainter {
  _ArtworkPainter({required this.palette, required this.hash});

  final List<Color> palette;
  final int hash;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [palette[0], palette[2]],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    final rng = math.Random(hash);
    final orbCenter = Offset(
      size.width * (0.28 + rng.nextDouble() * 0.45),
      size.height * (0.22 + rng.nextDouble() * 0.35),
    );
    final orbRadius = size.shortestSide * (0.26 + rng.nextDouble() * 0.14);
    final orbPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              palette[1].withValues(alpha: 0.92),
              palette[1].withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(center: orbCenter, radius: orbRadius * 1.4),
          );
    canvas.drawCircle(orbCenter, orbRadius * 1.4, orbPaint);

    // Horizon / ridge silhouette
    final path = Path()..moveTo(0, size.height);
    final baseY = size.height * 0.68;
    for (var i = 0; i <= 4; i++) {
      final x = size.width * (i / 4);
      final y = baseY + (rng.nextDouble() - 0.5) * size.height * 0.22;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = palette[2].withValues(alpha: 0.72));
  }

  @override
  bool shouldRepaint(covariant _ArtworkPainter oldDelegate) =>
      oldDelegate.hash != hash;
}
