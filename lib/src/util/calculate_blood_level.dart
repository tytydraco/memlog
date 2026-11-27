import 'dart:math' as math;

import 'package:memlog/src/data/storage.dart';

/// Returns the current blood level of memantine given all logged entries.
double calculateBloodLevel() {
  final nowMs = DateTime.now().millisecondsSinceEpoch;
  const baseHalfLifeMs = 80 * 60 * 60 * 1000.0;
  const alkalineMultiplier = 0.2; // 80% clearance reduction -> 20% clearance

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
