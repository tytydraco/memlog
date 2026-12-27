/// Evenly spaced calendar positions for a time axis.
class TimeTicks {
  const new _(this.times, this.unit);

  /// Creates ticks between [startMs] and [endMs] in local time, at least
  /// [minimumGapMs] apart.
  factory between({
    required double startMs,
    required double endMs,
    required double minimumGapMs,
  }) {
    final (unit, step) = _steps.firstWhere(
      (candidate) => candidate.$1.approximateMs * candidate.$2 >= minimumGapMs,
      orElse: () => _steps.last,
    );

    final start = DateTime.fromMillisecondsSinceEpoch(startMs.floor());
    final DateTime Function(int index) tickAt;
    switch (unit) {
      case .hour:
        tickAt = (i) => DateTime(start.year, start.month, start.day, i * step);
      case .day:
        // Count from a fixed day so ticks stay put while panning.
        final day =
            DateTime.utc(
              start.year,
              start.month,
              start.day,
            ).millisecondsSinceEpoch ~/
            TimeTickUnit.day.approximateMs;
        final offset = day % step;
        tickAt = (i) =>
            DateTime(start.year, start.month, start.day - offset + i * step);
      case .month:
        final offset = (start.month - 1) % step;
        tickAt = (i) => DateTime(start.year, start.month - offset + i * step);
      case .year:
        final offset = start.year % step;
        tickAt = (i) => DateTime(start.year - offset + i * step);
    }

    final times = <DateTime>[];
    for (var i = 0; ; i++) {
      final time = tickAt(i);
      if (time.millisecondsSinceEpoch > endMs) break;
      if (time.millisecondsSinceEpoch >= startMs) times.add(time);
    }
    return TimeTicks._(times, unit);
  }

  static const List<(TimeTickUnit, int)> _steps = [
    (.hour, 1),
    (.hour, 3),
    (.hour, 6),
    (.hour, 12),
    (.day, 1),
    (.day, 2),
    (.day, 7),
    (.day, 14),
    (.month, 1),
    (.month, 3),
    (.month, 6),
    (.year, 1),
    (.year, 2),
    (.year, 5),
    (.year, 10),
    (.year, 100),
    (.year, 1000),
  ];

  /// Tick positions, oldest first.
  final List<DateTime> times;

  /// Calendar unit that the ticks step by.
  final TimeTickUnit unit;
}

/// Calendar unit of a time axis step.
enum TimeTickUnit {
  /// Steps of hours.
  hour(60 * 60 * 1000),

  /// Steps of days.
  day(24 * 60 * 60 * 1000),

  /// Steps of months.
  month(30 * 24 * 60 * 60 * 1000),

  /// Steps of years.
  year(365 * 24 * 60 * 60 * 1000);

  new(this.approximateMs);

  /// Approximate length in milliseconds.
  final int approximateMs;
}
