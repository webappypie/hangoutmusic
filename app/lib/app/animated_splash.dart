import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Brand night background; same as `@color/hangout_launch_bg`.
const hangoutNight = Color(0xFF0E0920);
const _violet = Color(0xFF7C3AED);
const _orchid = Color(0xFFA855F7);
const _coral = Color(0xFFFF7A6B);

/// Animated brand splash shown over the app on cold start.
///
/// Its first frame is identical to the Android system splash (same night
/// colour, same mark, same size and position), so the hand-off is invisible.
/// Then: the equalizer bars come alive, radio waves ripple out, the mark lifts
/// to make room for "Hangout" and the tagline, and the whole splash dissolves
/// into the app underneath (which has been loading meanwhile).
/// Reduced motion → a short cross-fade only. Tap to skip.
class AnimatedSplash extends StatefulWidget {
  const AnimatedSplash({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<AnimatedSplash> createState() => _AnimatedSplashState();
}

class _AnimatedSplashState extends State<AnimatedSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _c =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2300),
        )..addStatusListener((s) {
          if (s == AnimationStatus.completed) _finish();
        });
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reduce = MediaQuery.of(context).disableAnimations;
      if (reduce) {
        // Jump to the composed state and just fade out.
        _c.value = 0.78;
      }
      _c.forward();
    });
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _seg(
    double t,
    double a,
    double b, [
    Curve curve = Curves.easeOutCubic,
  ]) => curve.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    // Sits above the Navigator: give text a Material ancestor and the theme's
    // type scale (otherwise Flutter draws its debug underline/fallback font).
    return Material(
      type: MaterialType.transparency,
      child: DefaultTextStyle(
        style: Theme.of(context).textTheme.bodyMedium ?? const TextStyle(),
        child: _build(context),
      ),
    );
  }

  Widget _build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _c.animateTo(1, duration: const Duration(milliseconds: 250)),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final lift = _seg(t, 0.28, 0.55, Curves.easeInOutCubic);
          final glow = _seg(t, 0.05, 0.45);
          final word = _seg(t, 0.42, 0.62);
          final tag = _seg(t, 0.54, 0.74);
          final out = _seg(t, 0.84, 1.0, Curves.easeInCubic);
          final size = MediaQuery.sizeOf(context);
          return Opacity(
            opacity: 1 - out,
            child: Transform.scale(
              scale: 1 + out * 0.06,
              child: ColoredBox(
                color: hangoutNight,
                child: SizedBox.expand(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Aurora glow drifting in behind the mark.
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _GlowPainter(progress: glow, drift: t),
                        ),
                      ),
                      // The mark: exactly the system splash icon (288dp box).
                      Transform.translate(
                        offset: Offset(0, -size.height * 0.07 * lift),
                        child: SizedBox(
                          width: 288,
                          height: 288,
                          child: CustomPaint(
                            painter: HangoutMarkPainter(
                              scale: 0.62,
                              bars: t,
                              ripple: _seg(t, 0.12, 0.95, Curves.linear),
                              pop:
                                  _seg(t, 0.0, 0.3, Curves.easeOutBack) -
                                  _seg(t, 0.0, 0.3),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 24,
                        right: 24,
                        top:
                            size.height / 2 +
                            144 -
                            size.height * 0.07 * lift -
                            18,
                        child: Column(
                          children: [
                            Opacity(
                              opacity: word,
                              child: Transform.translate(
                                offset: Offset(0, 16 * (1 - word)),
                                child: ShaderMask(
                                  shaderCallback: (r) => const LinearGradient(
                                    colors: [Colors.white, Color(0xFFE9D5FF)],
                                  ).createShader(r),
                                  child: const Text(
                                    'Hangout',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 44,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                      height: 1.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Opacity(
                              opacity: tag,
                              child: Transform.translate(
                                offset: Offset(0, 10 * (1 - tag)),
                                child: Text(
                                  'MUSIC THAT MOVES WITH YOU',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 3.2 + 1.2 * (1 - tag),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter({required this.progress, required this.drift});
  final double progress;
  final double drift;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final c = size.center(Offset.zero);
    void blob(Offset o, double r, Color color, double a) {
      canvas.drawCircle(
        o,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: a * progress),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: o, radius: r)),
      );
    }

    final w = size.width;
    blob(
      c + Offset(-w * 0.18 + w * 0.06 * drift, -w * 0.30),
      w * 0.85,
      _violet,
      0.55,
    );
    blob(
      c + Offset(w * 0.30 - w * 0.05 * drift, w * 0.35),
      w * 0.75,
      _coral,
      0.30,
    );
    blob(c + Offset(0, -w * 0.05), w * 0.45, _orchid, 0.25);
  }

  @override
  bool shouldRepaint(_GlowPainter old) =>
      old.progress != progress || old.drift != drift;
}

/// Draws the Hangout mark (pin + equalizer bars + radio waves) with the same
/// geometry as `tools/branding/brand.py`, so it matches the launcher icon and
/// the system splash pixel-for-pixel. [bars] animates the equalizer, [ripple]
/// sends rings outward, [pop] gives a small overshoot.
class HangoutMarkPainter extends CustomPainter {
  HangoutMarkPainter({
    this.scale = 0.62,
    this.bars = 0,
    this.ripple = 0,
    this.pop = 0,
  });

  final double scale;
  final double bars;
  final double ripple;
  final double pop;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final unit = s * 0.30 * scale * (1 + pop * 0.6);
    final cx = s / 2 - unit * 0.16;
    final cy = s / 2 - unit * 0.22;
    final tip = cy + unit * 1.78;

    // Ripples (radio) behind the pin.
    if (ripple > 0) {
      for (var i = 0; i < 3; i++) {
        final p = (ripple * 1.6 - i * 0.28).clamp(0.0, 1.0);
        if (p <= 0 || p >= 1) continue;
        canvas.drawCircle(
          Offset(cx, cy),
          unit * (1.1 + p * 2.4),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = unit * 0.06
            ..color = const Color(0xFFC4B5FD).withValues(alpha: (1 - p) * 0.45),
        );
      }
    }

    final pin = _pinPath(cx, cy, unit, tip);
    canvas.drawPath(
      pin.shift(Offset(0, unit * 0.10)),
      Paint()
        ..color = const Color(0xFF140632).withValues(alpha: 0.43)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.16),
    );
    canvas.drawPath(pin, Paint()..color = Colors.white);

    // Equalizer bars: start at the brand shape, then dance.
    const base = [0.58, 1.0, 0.74];
    final bw = unit * 0.22;
    final gap = unit * 0.14;
    final x0 = cx - (3 * bw + 2 * gap) / 2;
    final live =
        (bars * 3).clamp(0.0, 1.0) * (1 - ((bars - 0.75) * 4).clamp(0.0, 1.0));
    for (var i = 0; i < 3; i++) {
      final wobble = math.sin(bars * math.pi * 9 + i * 1.9) * 0.28 * live;
      final h = unit * 1.05 * (base[i] + wobble).clamp(0.25, 1.05);
      final rect = Rect.fromLTWH(
        x0 + i * (bw + gap),
        cy + unit * 0.05 - h / 2,
        bw,
        h,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(bw / 2)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_violet, _violet],
          ).createShader(rect),
      );
    }

    // Radio waves.
    final wc = Offset(cx + unit * 0.62, cy - unit * 0.48);
    final width = unit * 0.17;
    for (final (r, a) in [(0.72, 1.0), (1.08, 0.67)]) {
      final pulse = ripple > 0
          ? (0.75 + 0.25 * math.sin(ripple * math.pi * 6 - r * 4))
          : 1.0;
      final rad = unit * r - width / 2;
      canvas.drawArc(
        Rect.fromCircle(center: wc, radius: rad),
        _deg(-62),
        _deg(54),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: a * pulse),
      );
    }
  }

  static double _deg(double d) => d * math.pi / 180;

  static Path _pinPath(double cx, double cy, double r, double tip) {
    final d = tip - cy;
    final a = math.asin(r / d);
    final a0 = math.pi - (math.pi / 2 - a);
    final a1 = 2 * math.pi + (math.pi / 2 - a);
    final path = Path()..moveTo(cx + r * math.cos(a0), cy + r * math.sin(a0));
    path.arcTo(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      a0,
      a1 - a0,
      false,
    );
    path.lineTo(cx, tip);
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(HangoutMarkPainter old) =>
      old.bars != bars ||
      old.ripple != ripple ||
      old.pop != pop ||
      old.scale != scale;
}
