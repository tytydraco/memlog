import 'package:flutter/material.dart';
import 'package:memlog/src/util/blood_level_curve.dart';
import 'package:memlog/src/widgets/blood_level_painter.dart';

/// Small preview of the blood level history.
class BloodLevelCard extends StatelessWidget {
  /// Creates a new [BloodLevelCard].
  const new({required this.curve, required this.onTap, super.key});

  /// The curve to preview.
  final BloodLevelCurve curve;

  /// Called when the preview is tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final localizations = MaterialLocalizations.of(context);
    final range = curve.historyRange(DateTime.now().millisecondsSinceEpoch);

    String formatDate(double ms) => localizations.formatShortDate(
      DateTime.fromMillisecondsSinceEpoch(ms.round()),
    );
    final labelStyle = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );

    return Card.outlined(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Blood level history',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Icon(
                    Icons.open_in_full,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
              SizedBox(
                height: 96,
                width: double.infinity,
                child: CustomPaint(
                  painter: BloodLevelPainter(
                    curve: curve,
                    startMs: range.startMs,
                    endMs: range.endMs,
                    lineColor: colors.primary,
                    surfaceColor: colors.surface,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(formatDate(range.startMs), style: labelStyle),
                  Text(formatDate(range.endMs), style: labelStyle),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
