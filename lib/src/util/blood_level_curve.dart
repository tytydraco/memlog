import 'dart:math' as math;

import 'package:memlog/src/model/model_entry.dart';

/// Blood level of memantine as a function of time.
///
/// Running totals are stored at every dose, so evaluating any point in time is
/// a binary search instead of a pass over the entire log.
class BloodLevelCurve {
  /// Creates a new [BloodLevelCurve] from log [entries] in any order.
  ///
  /// The [halfLife] is in hours and the [alkalineFactor] is the clearance
  /// reduction in percent.
  new({
    required Iterable<ModelEntry> entries,
    required double halfLife,
    required double alkalineFactor,
  }) : _baseHalfLifeMs = halfLife * _msPerHour,
       _alkalineHalfLifeMs = alkalineFactor >= 100
           ? double.infinity
           : halfLife * _msPerHour / ((100 - alkalineFactor) / 100),
       doses = entries.toList()
         ..sort(
           (a, b) =>
               a.millisecondsSinceEpoch.compareTo(b.millisecondsSinceEpoch),
         ) {
    var base = 0.0;
    var alkaline = 0.0;
    var previousMs = 0;

    for (final dose in doses) {
      final elapsedMs = dose.millisecondsSinceEpoch - previousMs;
      base *= _remaining(elapsedMs, _baseHalfLifeMs);
      alkaline *= _remaining(elapsedMs, _alkalineHalfLifeMs);
      if (dose.isAlkalineUrine) {
        alkaline += dose.dosage;
      } else {
        base += dose.dosage;
      }

      _baseTotals.add(base);
      _alkalineTotals.add(alkaline);
      previousMs = dose.millisecondsSinceEpoch;
    }
  }

  static const double _msPerHour = 60 * 60 * 1000;

  /// Logged entries, oldest first.
  final List<ModelEntry> doses;

  final double _baseHalfLifeMs;
  final double _alkalineHalfLifeMs;

  /// Totals right after each dose, split by clearance rate.
  final List<double> _baseTotals = [];
  final List<double> _alkalineTotals = [];

  static double _remaining(num elapsedMs, double halfLifeMs) {
    if (elapsedMs <= 0) return 1;
    if (halfLifeMs <= 0) return 0;
    return math.pow(0.5, elapsedMs / halfLifeMs).toDouble();
  }

  /// Number of doses taken before [ms], or at [ms] too when [inclusive].
  int dosesBefore(num ms, {bool inclusive = false}) {
    var low = 0;
    var high = doses.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      final doseMs = doses[middle].millisecondsSinceEpoch;
      if (doseMs < ms || (inclusive && doseMs == ms)) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return low;
  }

  double _levelAfterDose(int index, num ms) {
    if (index < 0) return 0;
    final elapsedMs = ms - doses[index].millisecondsSinceEpoch;
    return _baseTotals[index] * _remaining(elapsedMs, _baseHalfLifeMs) +
        _alkalineTotals[index] * _remaining(elapsedMs, _alkalineHalfLifeMs);
  }

  /// Blood level in milligrams at [ms], including a dose taken at [ms].
  double levelAt(num ms) =>
      _levelAfterDose(dosesBefore(ms, inclusive: true) - 1, ms);

  /// Blood level in milligrams immediately before any dose taken at [ms].
  double levelBefore(num ms) => _levelAfterDose(dosesBefore(ms) - 1, ms);

  /// Highest blood level in milligrams between [startMs] and [endMs].
  ///
  /// Levels only ever rise at a dose, so only the doses need checking.
  double peakBetween(num startMs, num endMs) {
    var peak = levelAt(startMs);
    final last = dosesBefore(endMs, inclusive: true);
    for (var i = dosesBefore(startMs); i < last; i++) {
      peak = math.max(peak, _baseTotals[i] + _alkalineTotals[i]);
    }
    return peak;
  }

  /// Time span to chart: the first dose until [nowMs], or until the last dose
  /// when it is dated later. Always at least a day long.
  ({double startMs, double endMs}) historyRange(int nowMs) {
    const minimumMs = 24 * _msPerHour;
    if (doses.isEmpty) {
      return (startMs: nowMs - minimumMs, endMs: nowMs.toDouble());
    }

    final firstMs = doses.first.millisecondsSinceEpoch;
    final endMs = math.max(nowMs, doses.last.millisecondsSinceEpoch).toDouble();
    // Leave a little room to see the very first dose rise from zero.
    final spanMs = math.max((endMs - firstMs) * 1.02, minimumMs);
    return (startMs: endMs - spanMs, endMs: endMs);
  }
}
