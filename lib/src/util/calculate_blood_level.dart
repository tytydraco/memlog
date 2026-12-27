import 'package:memlog/src/data/storage.dart';
import 'package:memlog/src/util/blood_level_curve.dart';

/// Returns the blood level curve of memantine given all logged entries.
Future<BloodLevelCurve> loadBloodLevelCurve() async {
  final halfLife = await getHalfLife();
  final alkalineFactor = await getAlkalineFactor();

  return BloodLevelCurve(
    entries: entries,
    halfLife: halfLife,
    alkalineFactor: alkalineFactor,
  );
}
