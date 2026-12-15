import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/studio/studio_bridge.dart';
import '../../core/studio/studio_providers.dart';
import '../../design_system/tokens.dart';

/// How the selected range is used, which changes how it is drawn.
enum RangeMeaning {
  /// The range is kept (trim, fade): outside is dimmed.
  keep,

  /// The range is removed (cut): inside is hatched out.
  remove,

  /// Only [WaveformEditor.start] matters (split point).
  point,
}

/// Interactive waveform with draggable start/end handles and a playhead.
class WaveformEditor extends StatelessWidget {
  const WaveformEditor({
    super.key,
    required this.waveform,
    required this.start,
    required this.end,
    required this.onChanged,
    this.meaning = RangeMeaning.keep,
    this.playhead,
    this.height = 168,
  });

  final Waveform waveform;
  final Duration start;
  final Duration end;
  final RangeMeaning meaning;
  final Duration? playhead;
  final double height;
  final void Function(Duration start, Duration end) onChanged;

  static const _minGap = Duration(milliseconds: 300);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final total = waveform.duration.inMilliseconds.clamp(1, 1 << 31);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        double x(Duration d) => d.inMilliseconds / total * w;
        Duration at(double dx) =>
            Duration(milliseconds: (dx.clamp(0, w) / w * total).round());

        void drag(DragUpdateDetails d, bool isStart) {
          final t = at(d.localPosition.dx);
          if (meaning == RangeMeaning.point) {
            onChanged(t, end);
          } else if (isStart) {
            final limit = end - _minGap;
            onChanged(t > limit ? limit : t, end);
          } else {
            final limit = start + _minGap;
            onChanged(start, t < limit ? limit : t);
          }
        }

        bool nearStart(Offset p) =>
            meaning == RangeMeaning.point ||
            (p.dx - x(start)).abs() <= (p.dx - x(end)).abs();

        var draggingStart = true;
        return Semantics(
          label: meaning == RangeMeaning.point
              ? 'Split point at ${formatClock(start)}'
              : 'Selection ${formatClock(start)} to ${formatClock(end)}',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (d) =>
                draggingStart = nearStart(d.localPosition),
            onHorizontalDragUpdate: (d) => drag(d, draggingStart),
            onTapDown: (d) {
              draggingStart = nearStart(d.localPosition);
              drag(
                DragUpdateDetails(
                  globalPosition: d.globalPosition,
                  localPosition: d.localPosition,
                ),
                draggingStart,
              );
            },
            child: SizedBox(
              height: height,
              width: w,
              child: CustomPaint(
                painter: _WaveformPainter(
                  peaks: waveform.peaks,
                  startX: x(start),
                  endX: x(end),
                  playheadX: playhead == null ? null : x(playhead!),
                  meaning: meaning,
                  wave: c.accentPrimary,
                  waveDim: c.textMuted.withValues(alpha: 0.45),
                  handle: c.accentSecondary,
                  shade: c.bgBase.withValues(alpha: 0.55),
                  remove: c.error,
                  surface: c.bgSurface,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.peaks,
    required this.startX,
    required this.endX,
    required this.playheadX,
    required this.meaning,
    required this.wave,
    required this.waveDim,
    required this.handle,
    required this.shade,
    required this.remove,
    required this.surface,
  });

  final List<double> peaks;
  final double startX;
  final double endX;
  final double? playheadX;
  final RangeMeaning meaning;
  final Color wave;
  final Color waveDim;
  final Color handle;
  final Color shade;
  final Color remove;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(HangoutRadii.md),
    );
    canvas.drawRRect(rr, Paint()..color = surface);
    canvas.save();
    canvas.clipRRect(rr);

    final mid = size.height / 2;
    const barW = 2.0;
    const gap = 1.5;
    final count = (size.width / (barW + gap)).floor();
    final maxPeak = peaks.fold<double>(0.01, math.max);
    for (var i = 0; i < count; i++) {
      final cx = i * (barW + gap) + barW / 2;
      final p = peaks.isEmpty
          ? 0.0
          : peaks[(i / count * peaks.length).floor().clamp(
              0,
              peaks.length - 1,
            )];
      final h = math.max(2.0, (p / maxPeak) * (size.height * 0.42));
      final inside = cx >= startX && cx <= endX;
      final active = switch (meaning) {
        RangeMeaning.keep => inside,
        RangeMeaning.remove => !inside,
        RangeMeaning.point => true,
      };
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, mid), width: barW, height: h * 2),
          const Radius.circular(1),
        ),
        Paint()..color = active ? wave : waveDim,
      );
    }

    if (meaning == RangeMeaning.remove) {
      canvas.drawRect(
        Rect.fromLTRB(startX, 0, endX, size.height),
        Paint()..color = remove.withValues(alpha: 0.14),
      );
    } else if (meaning == RangeMeaning.keep) {
      canvas.drawRect(
        Rect.fromLTRB(0, 0, startX, size.height),
        Paint()..color = shade,
      );
      canvas.drawRect(
        Rect.fromLTRB(endX, 0, size.width, size.height),
        Paint()..color = shade,
      );
    }

    final hp = Paint()
      ..color = meaning == RangeMeaning.remove ? remove : handle
      ..strokeWidth = 2.5;
    void drawHandle(double hx) {
      canvas.drawLine(Offset(hx, 0), Offset(hx, size.height), hp);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(hx, mid), width: 12, height: 34),
          const Radius.circular(6),
        ),
        hp,
      );
    }

    drawHandle(startX);
    if (meaning != RangeMeaning.point) drawHandle(endX);

    if (playheadX != null) {
      canvas.drawLine(
        Offset(playheadX!, 0),
        Offset(playheadX!, size.height),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..strokeWidth = 1.5,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WaveformPainter old) =>
      old.startX != startX ||
      old.endX != endX ||
      old.playheadX != playheadX ||
      old.peaks != peaks ||
      old.wave != wave ||
      old.meaning != meaning;
}
