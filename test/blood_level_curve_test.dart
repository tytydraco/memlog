import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:memlog/src/model/model_entry.dart';
import 'package:memlog/src/util/blood_level_curve.dart';
import 'package:memlog/src/util/time_ticks.dart';

const int _hourMs = 60 * 60 * 1000;
final int _startMs = DateTime(2026).millisecondsSinceEpoch;

ModelEntry _entry(num hours, double dosage, {bool alkaline = false}) =>
    ModelEntry(
      millisecondsSinceEpoch: _startMs + (hours * _hourMs).round(),
      dosage: dosage,
      isAlkalineUrine: alkaline,
    );

BloodLevelCurve _curve(
  List<ModelEntry> entries, {
  double halfLife = 80,
  double alkalineFactor = 80,
}) => BloodLevelCurve(
  entries: entries,
  halfLife: halfLife,
  alkalineFactor: alkalineFactor,
);

void main() {
  test('matches summing the decay of every entry', () {
    final random = math.Random(1);
    final entries = [
      for (var i = 0; i < 200; i++)
        _entry(
          random.nextDouble() * 2000,
          random.nextInt(4) * 5,
          alkaline: random.nextBool(),
        ),
    ];
    final curve = _curve(entries);

    for (var hours = -10; hours < 2200; hours += 7) {
      final ms = _startMs + hours * _hourMs;
      var expected = 0.0;
      for (final entry in entries) {
        final elapsedMs = ms - entry.millisecondsSinceEpoch;
        if (elapsedMs < 0) continue;
        final halfLifeMs = 80 * _hourMs / (entry.isAlkalineUrine ? 0.2 : 1);
        expected += entry.dosage * math.pow(0.5, elapsedMs / halfLifeMs);
      }
      expect(curve.levelAt(ms), closeTo(expected, 1e-6));
    }
  });

  test('jumps at a dose', () {
    final curve = _curve([_entry(0, 10), _entry(80, 10), _entry(80, 5)]);
    final doseMs = _startMs + 80 * _hourMs;
    expect(curve.levelBefore(doseMs), closeTo(5, 1e-9));
    expect(curve.levelAt(doseMs), closeTo(20, 1e-9));
    expect(curve.peakBetween(_startMs, doseMs), closeTo(20, 1e-9));
    expect(curve.peakBetween(_startMs, doseMs - 1), closeTo(10, 1e-9));
  });

  test('stays finite at the ends of the settings sliders', () {
    for (final halfLife in [0.0, 200.0]) {
      for (final alkalineFactor in [0.0, 100.0]) {
        final curve = _curve(
          [_entry(0, 10), _entry(1, 10, alkaline: true)],
          halfLife: halfLife,
          alkalineFactor: alkalineFactor,
        );
        for (final hours in [0, 1, 2]) {
          expect(curve.levelAt(_startMs + hours * _hourMs).isFinite, isTrue);
        }
      }
    }
  });

  test('history covers every dose', () {
    final curve = _curve([_entry(500, 10), _entry(0, 10)]);
    final range = curve.historyRange(_startMs + 100 * _hourMs);
    expect(range.startMs, lessThan(_startMs));
    expect(range.endMs, _startMs + 500 * _hourMs);
  });

  test('time ticks are bounded and stay put while panning', () {
    for (var spanHours = 3.0; spanHours < 24 * 365 * 2000; spanHours *= 1.7) {
      final spanMs = spanHours * _hourMs;
      List<DateTime> ticks(double shift) => TimeTicks.between(
        startMs: _startMs + shift,
        endMs: _startMs + shift + spanMs,
        minimumGapMs: spanMs / 6,
      ).times;

      final before = ticks(0);
      final after = ticks(spanMs / 10);
      expect(before.length, lessThanOrEqualTo(8));
      final overlapStart = _startMs + spanMs / 10;
      final kept = before.where(
        (time) => time.millisecondsSinceEpoch >= overlapStart,
      );
      expect(after, containsAll(kept));
    }
  });
}
