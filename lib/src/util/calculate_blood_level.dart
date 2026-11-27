import 'dart:math' as math;

import 'package:memlog/src/data/storage.dart';

/// Returns the current blood level of memantine given all logged entries.
Future<double> calculateBloodLevel() async {
  final halfLife = await getHalfLife();
  final alkalineFactor = await getAlkalineFactor();

  final nowMs = DateTime.now().millisecondsSinceEpoch;
  final baseHalfLifeMs = halfLife * 60 * 60 * 1000.0;
  final alkalineMultiplier = (100 - alkalineFactor) / 100;

  var total = 0.0;

  for (final entry in entries) {
    final elapsedMs = nowMs - entry.millisecondsSinceEpoch;
    if (elapsedMs < 0) continue;

    final effectiveHalfLifeMs = entry.isAlkalineUrine
        ? baseHalfLifeMs / alkalineMultiplier
        : baseHalfLifeMs;

    final halfLivesElapsed = elapsedMs / effectiveHalfLifeMs;
    total += entry.dosage * math.pow(0.5, halfLivesElapsed);
  }

  return total;
}
