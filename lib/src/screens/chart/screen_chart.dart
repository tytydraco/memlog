import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:memlog/src/util/blood_level_curve.dart';
import 'package:memlog/src/util/time_ticks.dart';
import 'package:memlog/src/widgets/blood_level_painter.dart';

/// Screen with a navigable chart of the blood level history.
class ScreenChart extends StatefulWidget {
  /// Creates a new [ScreenChart].
  const new({required this.curve, super.key});

  /// The curve to chart.
  final BloodLevelCurve curve;

  @override
  State<ScreenChart> createState() => _ScreenChartState();
}

class _ScreenChartState extends State<ScreenChart>
    with SingleTickerProviderStateMixin {
  static const double _dayMs = 24 * 60 * 60 * 1000;
  static const double _minimumSpanMs = _dayMs / 8;
  static const double _zoomStep = 2;
  static const Map<String, double> _ranges = {
    'Week': 7 * _dayMs,
    'Month': 30 * _dayMs,
    '3 months': 91 * _dayMs,
    'Year': 365 * _dayMs,
  };

  late final double _nowMs = DateTime.now().millisecondsSinceEpoch.toDouble();
  late final ({double startMs, double endMs}) _history = widget.curve
      .historyRange(_nowMs.round());
  late double _startMs = _history.startMs;
  late double _endMs = _history.endMs;
  double? _selectedMs;

  /// Time held under the fingers, and the visible span, at gesture start.
  var _gestureAnchorMs = 0.0;
  var _gestureSpanMs = 0.0;
  var _gestureZoomed = false;

  late final _fling = AnimationController.unbounded(vsync: this)
    ..addListener(_onFlingTick);
  var _flingOffset = 0.0;

  /// Size of the plot, updated on layout.
  var _plotLeft = 0.0;
  var _plotWidth = 1.0;

  double get _spanMs => _endMs - _startMs;
  double get _historySpanMs => _history.endMs - _history.startMs;

  @override
  void dispose() {
    _fling.dispose();
    super.dispose();
  }

  double _timeAt(double x) => _startMs + (x - _plotLeft) / _plotWidth * _spanMs;

  /// Show [spanMs] from [startMs], kept within the history.
  void _show(double startMs, double spanMs) {
    final span = spanMs.clamp(_minimumSpanMs, _historySpanMs);
    setState(() {
      _startMs = math.max(
        math.min(startMs, _history.endMs - span),
        _history.startMs,
      );
      _endMs = _startMs + span;
    });
  }

  /// Zoom by [factor] while holding the time at [x] in place.
  void _zoom(double factor, {double? x}) {
    _fling.stop();
    final span = (_spanMs / factor).clamp(_minimumSpanMs, _historySpanMs);
    final fraction = x == null ? 0.5 : (x - _plotLeft) / _plotWidth;
    _show(_startMs + fraction * (_spanMs - span), span);
  }

  /// Show the latest [spanMs] of history.
  void _showLatest(double spanMs) {
    _fling.stop();
    _show(_history.endMs - spanMs, spanMs);
  }

  void _onScaleStart(ScaleStartDetails details) {
    _fling.stop();
    _gestureAnchorMs = _timeAt(details.localFocalPoint.dx);
    _gestureSpanMs = _spanMs;
    _gestureZoomed = details.pointerCount > 1;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final span = (_gestureSpanMs / details.scale).clamp(
      _minimumSpanMs,
      _historySpanMs,
    );
    final fraction = (details.localFocalPoint.dx - _plotLeft) / _plotWidth;
    _show(_gestureAnchorMs - fraction * span, span);
  }

  void _onScaleEnd(ScaleEndDetails details) {
    final velocity = details.velocity.pixelsPerSecond.dx;
    if (_gestureZoomed || velocity.abs() < kMinFlingVelocity) return;
    _flingOffset = 0;
    _fling.animateWith(
      ClampingScrollSimulation(position: 0, velocity: velocity),
    );
  }

  void _onFlingTick() {
    final delta = _fling.value - _flingOffset;
    _flingOffset = _fling.value;
    _show(_startMs - delta / _plotWidth * _spanMs, _spanMs);
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      _zoom(math.exp(-event.scrollDelta.dy / 400), x: event.localPosition.dx);
    });
  }

  /// Select the time at [position], snapping to a nearby marked dose.
  void _select(Offset position) {
    final curve = widget.curve;
    var selected = _timeAt(position.dx).clamp(_startMs, _endMs);

    if (BloodLevelPainter.showsDoses(curve, _startMs, _endMs, _plotWidth)) {
      final next = curve.dosesBefore(selected);
      final reachMs = BloodLevelPainter.doseDotGap / _plotWidth * _spanMs;
      var closestMs = reachMs;
      final touched = selected;
      for (final index in [next - 1, next]) {
        if (index < 0 || index >= curve.doses.length) continue;
        final doseMs = curve.doses[index].millisecondsSinceEpoch.toDouble();
        if (doseMs < _startMs || doseMs > _endMs) continue;
        final distanceMs = (doseMs - touched).abs();
        if (distanceMs >= closestMs) continue;
        closestMs = distanceMs;
        selected = doseMs;
      }
    }

    setState(() => _selectedMs = selected);
  }

  String _formatTime(DateTime time) =>
      MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(time),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      );

  String _formatTick(DateTime time, TimeTickUnit unit) {
    final localizations = MaterialLocalizations.of(context);
    return switch (unit) {
      .hour when time.hour != 0 => _formatTime(time),
      .hour || .day => localizations.formatShortMonthDay(time),
      // Drops the day from a date such as "Jan 1".
      .month when time.month != 1 =>
        localizations
            .formatShortMonthDay(time)
            .replaceAll(RegExp('[ 0-9]'), ''),
      .month || .year => localizations.formatYear(time),
    };
  }

  Widget _buildReadout() {
    final theme = Theme.of(context);
    final curve = widget.curve;
    final ms = _selectedMs ?? _nowMs;
    final time = DateTime.fromMillisecondsSinceEpoch(ms.round());

    final localizations = MaterialLocalizations.of(context);
    final caption = [
      if (_selectedMs == null)
        'Now'
      else ...[
        '${localizations.formatShortDate(time)}, ${_formatTime(time)}',
        for (final dose in curve.doses.getRange(
          curve.dosesBefore(ms),
          curve.dosesBefore(ms, inclusive: true),
        ))
          'Dose: ${dose.dosage}mg${dose.isAlkalineUrine ? ', alkaline' : ''}',
      ],
    ].join('\n');

    return ListTile(
      title: Text(
        '${curve.levelAt(ms).toStringAsFixed(1)}mg',
        style: theme.textTheme.headlineMedium,
      ),
      subtitle: Text(caption),
      trailing: _selectedMs == null
          ? null
          : IconButton(
              onPressed: () => setState(() => _selectedMs = null),
              tooltip: 'Clear selection',
              icon: const Icon(Icons.close),
            ),
    );
  }

  Widget _buildChart() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final axes = BloodLevelAxes(
      textStyle: theme.textTheme.labelSmall!.copyWith(
        color: colors.onSurfaceVariant,
      ),
      textScaler: MediaQuery.textScalerOf(context),
      gridColor: colors.outlineVariant,
      formatTick: _formatTick,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        _plotLeft = axes.left;
        _plotWidth = math.max(constraints.maxWidth - axes.left, 1);

        return Listener(
          onPointerSignal: _onPointerSignal,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: _onScaleStart,
            onScaleUpdate: _onScaleUpdate,
            onScaleEnd: _onScaleEnd,
            onTapDown: (_) => _fling.stop(),
            onTapUp: (details) => _select(details.localPosition),
            onLongPressStart: (details) => _select(details.localPosition),
            onLongPressMoveUpdate: (details) => _select(details.localPosition),
            child: Semantics(
              label: 'Blood level chart',
              child: CustomPaint(
                size: Size.infinite,
                painter: BloodLevelPainter(
                  curve: widget.curve,
                  startMs: _startMs,
                  endMs: _endMs,
                  lineColor: colors.primary,
                  surfaceColor: colors.surface,
                  axes: axes,
                  nowMs: _nowMs,
                  selectedMs: _selectedMs,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRanges() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        spacing: 8,
        children: [
          for (final MapEntry(key: label, value: spanMs) in _ranges.entries)
            if (spanMs < _historySpanMs)
              ActionChip(
                label: Text(label),
                onPressed: () => _showLatest(spanMs),
              ),
          ActionChip(
            label: const Text('All'),
            onPressed: () => _showLatest(_historySpanMs),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Blood level'),
        actions: [
          IconButton(
            onPressed: _spanMs < _historySpanMs
                ? () => _zoom(1 / _zoomStep)
                : null,
            tooltip: 'Zoom out',
            icon: const Icon(Icons.zoom_out),
          ),
          IconButton(
            onPressed: _spanMs > _minimumSpanMs ? () => _zoom(_zoomStep) : null,
            tooltip: 'Zoom in',
            icon: const Icon(Icons.zoom_in),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildReadout(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                child: _buildChart(),
              ),
            ),
            _buildRanges(),
          ],
        ),
      ),
    );
  }
}
