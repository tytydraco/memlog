/// Memantine log data model.
class ModelEntry {
  /// Creates a new [ModelEntry].
  new({
    required this.millisecondsSinceEpoch,
    required this.isAlkalineUrine,
    required this.dosage,
  });

  /// Creates a new [ModelEntry] from JSON.
  new fromJson(Map<String, dynamic> json)
    : millisecondsSinceEpoch = json['millisecondsSinceEpoch'] as int,
      isAlkalineUrine = json['isAlkalineUrine'] as bool,
      dosage = json['dosage'] as double;

  /// Log time in milliseconds since epoch format.
  final int millisecondsSinceEpoch;

  /// Urine alkalinity.
  final bool isAlkalineUrine;

  /// Memantine dosage in milligrams.
  final double dosage;

  /// Returns a JSON serialized entry.
  Map<String, dynamic> toJson() => {
    'millisecondsSinceEpoch': millisecondsSinceEpoch,
    'isAlkalineUrine': isAlkalineUrine,
    'dosage': dosage,
  };
}
