import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:memlog/src/util/blood_level_curve.dart';
import 'package:memlog/src/util/time_ticks.dart';

/// Axis text settings of a [BloodLevelPainter].
class BloodLevelAxes {
  /// Creates a new [BloodLevelAxes].
  const new({
    required this.textStyle,
    required this.textScaler,
    required this.gridColor,
    required this.formatTick,
  });

  /// Style of the axis labels.
  final TextStyle textStyle;

  /// Scale of the axis labels.
  final TextScaler textScaler;

  /// Color of the grid lines.
  final Color gridColor;

  /// Formats a label of the time axis.
  final String Function(DateTime time, TimeTickUnit unit) formatTick;

  double get _lineHeight => textScaler.scale(textStyle.fontSize!) * 1.4;

  /// Space left of the plot, for level labels.
  double get left => _lineHeight * 2 + 8;

  /// Space below the plot, for time labels.
  double get bottom => _lineHeight + 8;
}

/// Paints a [BloodLevelCurve] between two points in time.
class BloodLevelPainter extends CustomPainter {
  /// Creates a new [BloodLevelPainter].
  const new({
    required this.curve,
    required this.startMs,
    required this.endMs,
    required this.lineColor,
    required this.surfaceColor,
    this.axes,
    this.nowMs,
    this.selectedMs,
  });

  /// Smallest average gap in pixels between doses to draw a dot for each.
  static const doseDotGap = 14.0;

  /// The curve to paint.
  final BloodLevelCurve curve;

  /// Time at the left edge of the plot.
  final double startMs;

  /// Time at the right edge of the plot.
  final double endMs;

  /// Color of the curve.
  final Color lineColor;

  /// Color behind the chart.
  final Color surfaceColor;

  /// Axis settings, or null to paint the curve alone.
  final BloodLevelAxes? axes;

  /// Time to mark as the present, if any.
  final double? nowMs;

  /// Time to highlight, if any.
  final double? selectedMs;

  /// Whether individual doses are far enough apart to be marked.
  static bool showsDoses(
    BloodLevelCurve curve,
    double startMs,
    double endMs,
    double width,
  ) {
    final count =
        curve.dosesBefore(endMs, inclusive: true) - curve.dosesBefore(startMs);
    return count * doseDotGap <= width;
  }

  /// Returns a round axis step that splits [peak] into about [count] parts.
  static double levelStep(double peak, int count) {
    final rough = peak / math.max(count, 1);
    if (rough <= 0) return 1;
    final magnitude = math
        .pow(10, (math.log(rough) / math.ln10).floor())
        .toDouble();
    for (final factor in [1, 2, 5]) {
      if (factor * magnitude >= rough) return factor * magnitude;
    }
    return 10 * magnitude;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final axes = this.axes;
    final plot = Rect.fromLTRB(
      axes?.left ?? 0,
      8,
      size.width,
      size.height - (axes?.bottom ?? 0),
    );
    if (plot.width <= 0 || plot.height <= 0 || endMs <= startMs) return;

    final peak = curve.peakBetween(startMs, endMs);
    final top = peak > 0 ? peak * 1.1 : 1.0;
    double toX(num ms) =>
        plot.left + (ms - startMs) / (endMs - startMs) * plot.width;
    double toY(double level) => plot.bottom - level / top * plot.height;

    if (axes != null) _paintAxes(canvas, axes, plot, top, toX, toY);

    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(plot.left, 0, plot.right, plot.bottom + 1));
    _paintCurve(canvas, plot, toX, toY);
    canvas.restore();

    final guide = Paint()
      ..color = axes?.textStyle.color ?? lineColor
      ..strokeWidth = 1;
    final now = nowMs;
    if (now != null && now > startMs && now < endMs) {
      canvas.drawLine(
        Offset(toX(now), plot.top),
        Offset(toX(now), plot.bottom),
        guide,
      );
    }

    final selected = selectedMs;
    if (selected != null && selected >= startMs && selected <= endMs) {
      final x = toX(selected);
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), guide);
      _paintDot(canvas, Offset(x, toY(curve.levelAt(selected))), 5);
    }
  }

  void _paintAxes(
    Canvas canvas,
    BloodLevelAxes axes,
    Rect plot,
    double top,
    double Function(num) toX,
    double Function(double) toY,
  ) {
    final grid = Paint()
      ..color = axes.gridColor
      ..strokeWidth = 1;

    final step = levelStep(top, plot.height ~/ 56);
    final decimals = step >= 1 ? 0 : (-math.log(step) / math.ln10).ceil();
    for (var i = 0; i * step <= top; i++) {
      final y = toY(i * step);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      final label = _label(axes, (i * step).toStringAsFixed(decimals));
      label
        ..paint(
          canvas,
          Offset(plot.left - 8 - label.width, y - label.height / 2),
        )
        ..dispose();
    }

    final labelWidth = axes.textScaler.scale(axes.textStyle.fontSize!) * 4.6;
    final ticks = TimeTicks.between(
      startMs: startMs,
      endMs: endMs,
      minimumGapMs: labelWidth / plot.width * (endMs - startMs),
    );
    for (final time in ticks.times) {
      final x = toX(time.millisecondsSinceEpoch);
      canvas.drawLine(Offset(x, plot.bottom), Offset(x, plot.bottom + 4), grid);
      final label = _label(axes, axes.formatTick(time, ticks.unit));
      final left = x - label.width / 2;
      // Skip labels that would be cut off at either edge.
      if (left >= plot.left - 8 && left + label.width <= plot.right) {
        label.paint(canvas, Offset(left, plot.bottom + 6));
      }
      label.dispose();
    }
  }

  TextPainter _label(BloodLevelAxes axes, String text) => TextPainter(
    text: TextSpan(text: text, style: axes.textStyle),
    textScaler: axes.textScaler,
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  void _paintCurve(
    Canvas canvas,
    Rect plot,
    double Function(num) toX,
    double Function(double) toY,
  ) {
    final path = Path()..moveTo(plot.left, toY(curve.levelBefore(startMs)));
    void lineTo(num ms, double level) => path.lineTo(toX(ms), toY(level));

    // Sample the decay every two pixels, and every dose exactly, so no peak is
    // lost however far the chart is zoomed out.
    final last = curve.dosesBefore(endMs, inclusive: true);
    final first = curve.dosesBefore(startMs);
    final stepMs = (endMs - startMs) / plot.width * 2;
    var sampleMs = startMs + stepMs;
    for (var i = first; i <= last; i++) {
      final untilMs = i < last
          ? curve.doses[i].millisecondsSinceEpoch.toDouble()
          : endMs;
      for (; sampleMs < untilMs; sampleMs += stepMs) {
        lineTo(sampleMs, curve.levelAt(sampleMs));
      }
      if (i < last) lineTo(untilMs, curve.levelBefore(untilMs));
      lineTo(untilMs, curve.levelAt(untilMs));
    }

    final dotted =
        axes != null && showsDoses(curve, startMs, endMs, plot.width);
    final area = Path.from(path)
      ..lineTo(plot.right, plot.bottom)
      ..lineTo(plot.left, plot.bottom)
      ..close();
    canvas
      ..drawPath(area, Paint()..color = lineColor.withValues(alpha: 0.12))
      ..drawPath(
        path,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = dotted ? 2 : 1.5
          ..strokeJoin = StrokeJoin.round,
      );

    if (!dotted) return;
    for (final dose in curve.doses.getRange(first, last)) {
      final ms = dose.millisecondsSinceEpoch;
      _paintDot(canvas, Offset(toX(ms), toY(curve.levelAt(ms))), 4);
    }
  }

  void _paintDot(Canvas canvas, Offset center, double radius) {
    canvas
      ..drawCircle(center, radius + 2, Paint()..color = surfaceColor)
      ..drawCircle(center, radius, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(BloodLevelPainter oldDelegate) => true;
}
