import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/player_style.dart';
import '../home/home_stage.dart' show homeAmbientMotionProvider;

/// A Premium Now Playing "stage": a small drawn device that moves with the
/// music. Purely visual; transport controls stay on the screen below it.
///
/// [progress] is 0..1 for songs and null for live radio. Motion runs only
/// while [playing], never under reduced motion, and never when ambient
/// motion is off (widget tests).
class PlayerSkin extends ConsumerStatefulWidget {
  const PlayerSkin({
    super.key,
    required this.style,
    required this.title,
    required this.subtitle,
    required this.playing,
    required this.progress,
    this.elapsed = Duration.zero,
    this.label,
    this.animate = true,
  });

  final PlayerStyle style;
  final String title;
  final String subtitle;
  final bool playing;
  final double? progress;
  final Duration elapsed;

  /// Round artwork for the record label (Turntable).
  final Widget? label;

  /// False for still previews (style picker).
  final bool animate;

  /// Width : height of every skin.
  static const aspect = 1.6;

  @override
  ConsumerState<PlayerSkin> createState() => _PlayerSkinState();
}

class _PlayerSkinState extends ConsumerState<PlayerSkin>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(PlayerSkin old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final run =
        widget.animate &&
        widget.playing &&
        ref.read(homeAmbientMotionProvider) &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (run && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!run && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${widget.style.label} player: ${widget.title}',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: PlayerSkin.aspect,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            return AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final t = _ctrl.value;
                return switch (widget.style) {
                  PlayerStyle.turntable => _turntable(size, t),
                  PlayerStyle.cd => _cd(size, t),
                  _ => CustomPaint(
                    size: size,
                    painter: switch (widget.style) {
                      PlayerStyle.cassette => _CassettePainter(
                        t: t,
                        progress: widget.progress ?? (t * 0.999),
                        title: widget.title,
                      ),
                      PlayerStyle.vintageRadio => _RadioPainter(
                        t: t,
                        progress: widget.progress,
                        playing: widget.playing,
                        title: widget.title,
                      ),
                      _ => _BoomboxPainter(
                        t: t,
                        playing: widget.playing,
                        elapsed: widget.elapsed,
                      ),
                    },
                  ),
                };
              },
            );
          },
        ),
      ),
    );
  }

  /// Artwork stretched to cover the whole round label, whatever size the
  /// artwork widget draws itself at (station logos are fixed-size).
  static Widget _fill(Widget? label, Color fallback) => label == null
      ? ColoredBox(color: fallback)
      : SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: label,
          ),
        );

  /// Free: the album art printed on a CD that turns while it plays.
  Widget _cd(Size size, double t) {
    final d = size.height * 0.88;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF15151C),
        borderRadius: BorderRadius.circular(size.height * 0.12),
      ),
      child: Center(
        child: SizedBox(
          width: d,
          height: d,
          child: Stack(
            children: [
              Positioned.fill(
                child: Transform.rotate(
                  angle: t * 2 * math.pi * 2,
                  child: ClipOval(
                    child: _fill(widget.label, const Color(0xFF534AB7)),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(painter: _CdPainter(t: t)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _turntable(Size size, double t) {
    final recordD = size.height * 0.84;
    final left = size.height * 0.08;
    final top = (size.height - recordD) / 2;
    final labelD = recordD * 0.34;
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _TurntablePainter(
              recordRect: Rect.fromLTWH(left, top, recordD, recordD),
              progress: widget.progress ?? 0.5,
            ),
          ),
        ),
        Positioned(
          left: left + (recordD - labelD) / 2,
          top: top + (recordD - labelD) / 2,
          width: labelD,
          height: labelD,
          child: Transform.rotate(
            angle: t * 2 * math.pi * 3,
            child: ClipOval(
              child: _fill(widget.label, const Color(0xFFD4537E)),
            ),
          ),
        ),
        // Tonearm drawn last so it sits on the record.
        Positioned.fill(
          child: CustomPaint(
            painter: _TonearmPainter(
              recordRect: Rect.fromLTWH(left, top, recordD, recordD),
              progress: widget.progress ?? 0.5,
              lift: widget.playing ? 0 : 1,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// CD

class _CdPainter extends CustomPainter {
  _CdPainter({required this.t});
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    // Rainbow sheen that stays put while the disc turns under it.
    final sheen = Paint()
      ..shader = SweepGradient(
        colors: [
          Colors.white.withValues(alpha: 0),
          const Color(0xFF22D3EE).withValues(alpha: 0.28),
          const Color(0xFFFF3EA5).withValues(alpha: 0.22),
          Colors.white.withValues(alpha: 0),
          const Color(0xFFFAC775).withValues(alpha: 0.22),
          Colors.white.withValues(alpha: 0),
        ],
        stops: const [0, 0.12, 0.22, 0.5, 0.62, 0.75],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, sheen);
    canvas.drawCircle(
      c,
      r - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.5),
    );
    // Clear inner ring and centre hole.
    canvas.drawCircle(
      c,
      r * 0.24,
      Paint()..color = const Color(0xFFD3D1C7).withValues(alpha: 0.85),
    );
    canvas.drawCircle(c, r * 0.1, Paint()..color = const Color(0xFF15151C));
  }

  @override
  bool shouldRepaint(_CdPainter old) => false;
}

// ---------------------------------------------------------------------------
// Turntable

class _TurntablePainter extends CustomPainter {
  _TurntablePainter({required this.recordRect, required this.progress});
  final Rect recordRect;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height * 0.12);
    final body = RRect.fromRectAndRadius(Offset.zero & size, r);
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4A3220), Color(0xFF2A1C12)],
        ).createShader(Offset.zero & size),
    );
    // Wood grain.
    final grain = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    for (var y = 6.0; y < size.height; y += 7) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y + 3), grain);
    }
    // Platter and record.
    final c = recordRect.center;
    final rr = recordRect.width / 2;
    canvas.drawCircle(c, rr + 3, Paint()..color = const Color(0xFF8C8C94));
    canvas.drawCircle(c, rr, Paint()..color = const Color(0xFF07070A));
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.07);
    for (var g = rr * 0.38; g < rr - 3; g += 3) {
      canvas.drawCircle(c, g, groove);
    }
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: rr * 0.7),
      -2.5,
      0.8,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = rr * 0.35
        ..color = Colors.white.withValues(alpha: 0.05),
    );
    // Speed knob and power light on the right.
    final knob = Offset(size.width * 0.9, size.height * 0.82);
    canvas.drawCircle(
      knob,
      size.height * 0.07,
      Paint()..color = const Color(0xFFB4B2A9),
    );
    canvas.drawCircle(
      knob,
      size.height * 0.035,
      Paint()..color = const Color(0xFF5F5E5A),
    );
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.84),
      size.height * 0.022,
      Paint()..color = const Color(0xFFE24B4A),
    );
  }

  @override
  bool shouldRepaint(_TurntablePainter old) =>
      old.progress != progress || old.recordRect != recordRect;
}

class _TonearmPainter extends CustomPainter {
  _TonearmPainter({
    required this.recordRect,
    required this.progress,
    required this.lift,
  });
  final Rect recordRect;
  final double progress;
  final double lift;

  @override
  void paint(Canvas canvas, Size size) {
    final pivot = Offset(
      recordRect.right + size.height * 0.2,
      size.height * 0.16,
    );
    final rr = recordRect.width / 2;
    // From the record's outer edge (start) to near the label (end).
    final startR = rr * 0.92;
    final endR = rr * 0.42;
    final rad = startR - (startR - endR) * progress.clamp(0.0, 1.0);
    final c = recordRect.center;
    // Needle point on the record, a little above its right-hand side.
    const a = -0.35;
    var tip = c + Offset(math.cos(a), math.sin(a)) * rad;
    // Resting arm swings out to the side.
    tip = Offset.lerp(
      tip,
      Offset(pivot.dx - size.height * 0.05, size.height * 0.85),
      lift,
    )!;

    final arm = Paint()
      ..color = const Color(0xFFD3D1C7)
      ..strokeWidth = size.height * 0.035
      ..strokeCap = StrokeCap.round;
    final elbow = Offset(
      pivot.dx - size.height * 0.04,
      (pivot.dy + tip.dy) / 2 + size.height * 0.1,
    );
    canvas.drawLine(pivot, elbow, arm);
    canvas.drawLine(elbow, tip, arm);
    canvas.drawCircle(
      pivot,
      size.height * 0.07,
      Paint()..color = const Color(0xFFB4B2A9),
    );
    canvas.drawCircle(
      pivot,
      size.height * 0.03,
      Paint()..color = const Color(0xFF444441),
    );
    final head = Rect.fromCenter(
      center: tip,
      width: size.height * 0.08,
      height: size.height * 0.055,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(head, const Radius.circular(3)),
      Paint()..color = const Color(0xFF2C2C2A),
    );
  }

  @override
  bool shouldRepaint(_TonearmPainter old) =>
      old.progress != progress || old.lift != lift;
}

// ---------------------------------------------------------------------------
// Cassette

class _CassettePainter extends CustomPainter {
  _CassettePainter({
    required this.t,
    required this.progress,
    required this.title,
  });
  final double t;
  final double progress;
  final String title;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final shell = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(h * 0.08),
    );
    canvas.drawRRect(shell, Paint()..color = const Color(0xFFE8DCC4));
    // Screws.
    final screw = Paint()..color = const Color(0xFFB4A88E);
    for (final o in [
      Offset(h * 0.07, h * 0.07),
      Offset(size.width - h * 0.07, h * 0.07),
      Offset(h * 0.07, h * 0.93),
      Offset(size.width - h * 0.07, h * 0.93),
    ]) {
      canvas.drawCircle(o, h * 0.025, screw);
    }
    // Paper label with the song title.
    final labelRect = Rect.fromLTWH(
      h * 0.14,
      h * 0.1,
      size.width - h * 0.28,
      h * 0.22,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(labelRect, Radius.circular(h * 0.03)),
      Paint()..color = const Color(0xFFF7F1E4),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        labelRect.left,
        labelRect.bottom - h * 0.03,
        labelRect.width,
        h * 0.03,
      ),
      Paint()..color = const Color(0xFFD85A30),
    );
    _text(
      canvas,
      'A  ·  $title',
      Offset(labelRect.left + h * 0.04, labelRect.top + h * 0.035),
      labelRect.width - h * 0.08,
      h * 0.1,
      const Color(0xFF2C2C2A),
    );
    // Tape window.
    final win = Rect.fromLTWH(
      h * 0.22,
      h * 0.4,
      size.width - h * 0.44,
      h * 0.36,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(win, Radius.circular(h * 0.05)),
      Paint()..color = const Color(0xFF2C2C2A),
    );
    final reelR = h * 0.13;
    final lc = Offset(win.left + win.width * 0.24, win.center.dy);
    final rc = Offset(win.right - win.width * 0.24, win.center.dy);
    // Tape packs: the left one empties as the song plays.
    final p = progress.clamp(0.0, 1.0);
    final tape = Paint()..color = const Color(0xFF5C3A1E);
    canvas.drawCircle(lc, reelR * (0.55 + 0.75 * (1 - p)), tape);
    canvas.drawCircle(rc, reelR * (0.55 + 0.75 * p), tape);
    // Tape between the packs.
    canvas.drawLine(
      Offset(lc.dx, win.bottom - h * 0.03),
      Offset(rc.dx, win.bottom - h * 0.03),
      Paint()
        ..color = const Color(0xFF5C3A1E)
        ..strokeWidth = 2,
    );
    for (final (c, dir) in [(lc, 1.0), (rc, 1.0)]) {
      canvas.drawCircle(
        c,
        reelR * 0.55,
        Paint()..color = const Color(0xFFF5EFE2),
      );
      final spoke = Paint()
        ..color = const Color(0xFF888780)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 6; i++) {
        final a = t * 2 * math.pi * 4 * dir + i * math.pi / 3;
        canvas.drawLine(
          c + Offset(math.cos(a), math.sin(a)) * reelR * 0.18,
          c + Offset(math.cos(a), math.sin(a)) * reelR * 0.45,
          spoke,
        );
      }
      canvas.drawCircle(
        c,
        reelR * 0.14,
        Paint()..color = const Color(0xFF444441),
      );
    }
    // Bottom trapezoid.
    final path = Path()
      ..moveTo(h * 0.5, h)
      ..lineTo(h * 0.62, h * 0.84)
      ..lineTo(size.width - h * 0.62, h * 0.84)
      ..lineTo(size.width - h * 0.5, h)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFD6C8AC));
  }

  @override
  bool shouldRepaint(_CassettePainter old) =>
      old.t != t || old.progress != progress || old.title != title;
}

// ---------------------------------------------------------------------------
// Vintage radio

class _RadioPainter extends CustomPainter {
  _RadioPainter({
    required this.t,
    required this.progress,
    required this.playing,
    required this.title,
  });
  final double t;
  final double? progress;
  final bool playing;
  final String title;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final body = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(h * 0.14),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF5A3D24), Color(0xFF33220F)],
        ).createShader(Offset.zero & size),
    );
    // Dial window.
    final dial = Rect.fromLTWH(
      h * 0.12,
      h * 0.1,
      size.width - h * 0.24,
      h * 0.32,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(dial, Radius.circular(h * 0.05)),
      Paint()
        ..color = playing ? const Color(0xFFF7E6BE) : const Color(0xFFE2D3B0),
    );
    final scale = const Color(0xFF633806);
    const marks = ['88', '92', '96', '100', '104', '108'];
    for (var i = 0; i < marks.length; i++) {
      final x =
          dial.left +
          h * 0.08 +
          (dial.width - h * 0.16) * i / (marks.length - 1);
      _text(
        canvas,
        marks[i],
        Offset(x - h * 0.06, dial.top + h * 0.04),
        h * 0.14,
        h * 0.075,
        scale,
        center: true,
      );
      canvas.drawLine(
        Offset(x, dial.bottom - h * 0.1),
        Offset(x, dial.bottom - h * 0.04),
        Paint()
          ..color = scale
          ..strokeWidth = 1.4,
      );
    }
    for (var i = 0; i <= 25; i++) {
      final x = dial.left + h * 0.08 + (dial.width - h * 0.16) * i / 25;
      canvas.drawLine(
        Offset(x, dial.bottom - h * 0.07),
        Offset(x, dial.bottom - h * 0.04),
        Paint()
          ..color = scale.withValues(alpha: 0.6)
          ..strokeWidth = 1,
      );
    }
    // Needle: song progress, or a gently drifting tuned station for radio.
    final pos = progress ?? (0.58 + 0.01 * math.sin(t * 2 * math.pi));
    final nx =
        dial.left + h * 0.08 + (dial.width - h * 0.16) * pos.clamp(0.0, 1.0);
    canvas.drawLine(
      Offset(nx, dial.top + h * 0.03),
      Offset(nx, dial.bottom - h * 0.02),
      Paint()
        ..color = const Color(0xFFE24B4A)
        ..strokeWidth = 2.4,
    );
    // Speaker grille.
    final grille = Rect.fromLTWH(
      h * 0.38,
      h * 0.52,
      size.width - h * 0.76,
      h * 0.36,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(grille, Radius.circular(h * 0.04)),
      Paint()..color = const Color(0xFF241709),
    );
    final slat = Paint()
      ..color = const Color(0xFF8A6A45)
      ..strokeWidth = 2;
    for (
      var y = grille.top + h * 0.05;
      y < grille.bottom - h * 0.02;
      y += h * 0.055
    ) {
      canvas.drawLine(
        Offset(grille.left + h * 0.04, y),
        Offset(grille.right - h * 0.04, y),
        slat,
      );
    }
    // Knobs.
    for (final x in [h * 0.2, size.width - h * 0.2]) {
      final k = Offset(x, h * 0.7);
      canvas.drawCircle(k, h * 0.12, Paint()..color = const Color(0xFFD3C29E));
      canvas.drawCircle(k, h * 0.09, Paint()..color = const Color(0xFF8A7655));
      final a = x < size.width / 2 ? -0.8 + pos * 1.6 : 0.4;
      canvas.drawLine(
        k,
        k +
            Offset(math.cos(a - math.pi / 2), math.sin(a - math.pi / 2)) *
                h *
                0.08,
        Paint()
          ..color = const Color(0xFF2C2C2A)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }
    // On-air lamp.
    final lamp = Offset(size.width / 2, h * 0.94);
    if (playing) {
      canvas.drawCircle(
        lamp,
        h * 0.05,
        Paint()
          ..color = const Color(0xFFEF9F27)
              .withValues(alpha: 0.35 + 0.25 * math.sin(t * 2 * math.pi).abs()),
      );
    }
    canvas.drawCircle(
      lamp,
      h * 0.025,
      Paint()
        ..color = playing ? const Color(0xFFFAC775) : const Color(0xFF5F5E5A),
    );
  }

  @override
  bool shouldRepaint(_RadioPainter old) =>
      old.t != t || old.progress != progress || old.playing != playing;
}

// ---------------------------------------------------------------------------
// Boombox

class _BoomboxPainter extends CustomPainter {
  _BoomboxPainter({
    required this.t,
    required this.playing,
    required this.elapsed,
  });
  final double t;
  final bool playing;
  final Duration elapsed;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    // Handle.
    final handle = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.28, 0, size.width * 0.44, h * 0.16),
      Radius.circular(h * 0.06),
    );
    canvas.drawRRect(
      handle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.04
        ..color = const Color(0xFF5F5E5A),
    );
    final bodyRect = Rect.fromLTWH(0, h * 0.1, size.width, h * 0.9);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, Radius.circular(h * 0.1)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4A4A52), Color(0xFF2A2A30)],
        ).createShader(bodyRect),
    );
    // Beat: a punchy pulse 2x per cycle (~120 bpm feel), only while playing.
    double beat(double phase) {
      if (!playing) return 0;
      final x = (t * 8 + phase) % 1.0;
      return math.pow(1 - x, 3).toDouble();
    }

    final sr = h * 0.25;
    for (final (cx, phase) in [(h * 0.33, 0.0), (size.width - h * 0.33, 0.5)]) {
      final c = Offset(cx, bodyRect.center.dy + h * 0.02);
      canvas.drawCircle(c, sr * 1.08, Paint()..color = const Color(0xFF7A7A82));
      canvas.drawCircle(c, sr, Paint()..color = const Color(0xFF15151A));
      final pulse = 1 + 0.08 * beat(phase);
      canvas.drawCircle(
        c,
        sr * 0.72 * pulse,
        Paint()..color = const Color(0xFF2E2E36),
      );
      canvas.drawCircle(
        c,
        sr * 0.72 * pulse,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.12),
      );
      canvas.drawCircle(
        c,
        sr * 0.26 * pulse,
        Paint()..color = const Color(0xFF5F5E5A),
      );
    }
    // Centre: LCD time and level bars.
    final lcd = Rect.fromLTWH(
      size.width / 2 - h * 0.22,
      bodyRect.top + h * 0.16,
      h * 0.44,
      h * 0.24,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lcd, Radius.circular(h * 0.03)),
      Paint()..color = const Color(0xFF0E1A0A),
    );
    final m = elapsed.inMinutes.toString().padLeft(2, '0');
    final s = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
    _text(
      canvas,
      '$m:$s',
      lcd.topLeft + Offset(0, h * 0.04),
      lcd.width,
      h * 0.11,
      const Color(0xFF97C459),
      center: true,
      mono: true,
    );
    final bars = Rect.fromLTWH(
      lcd.left,
      lcd.bottom + h * 0.06,
      lcd.width,
      h * 0.2,
    );
    const n = 7;
    final bw = bars.width / (n * 1.6);
    for (var i = 0; i < n; i++) {
      final lv = playing
          ? 0.25 +
                0.75 *
                    (0.5 + 0.5 * math.sin(t * 2 * math.pi * 6 + i * 1.3)).abs()
          : 0.15;
      final bh = bars.height * lv;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            bars.left + i * bw * 1.6 + bw * 0.3,
            bars.bottom - bh,
            bw,
            bh,
          ),
          const Radius.circular(2),
        ),
        Paint()
          ..color = i.isEven
              ? const Color(0xFFEF9F27)
              : const Color(0xFFD85A30),
      );
    }
    // Buttons row.
    for (var i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            lcd.left + i * (lcd.width / 4) + 3,
            bodyRect.bottom - h * 0.14,
            lcd.width / 4 - 6,
            h * 0.07,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFF888780),
      );
    }
  }

  @override
  bool shouldRepaint(_BoomboxPainter old) =>
      old.t != t || old.playing != playing || old.elapsed != elapsed;
}

// ---------------------------------------------------------------------------

void _text(
  Canvas canvas,
  String text,
  Offset at,
  double maxWidth,
  double fontSize,
  Color color, {
  bool center = false,
  bool mono = false,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        fontFamily: mono ? 'monospace' : null,
        letterSpacing: mono ? 2 : 0,
      ),
    ),
    maxLines: 1,
    ellipsis: '…',
    textAlign: center ? TextAlign.center : TextAlign.left,
    textDirection: TextDirection.ltr,
  )..layout(minWidth: center ? maxWidth : 0, maxWidth: maxWidth);
  tp.paint(canvas, at);
}
