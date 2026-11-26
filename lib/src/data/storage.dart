import 'dart:convert';

import 'package:memlog/src/model/model_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Instance of [SharedPreferences].
SharedPreferences? sharedPreferences;

/// Memantine log entries.
List<ModelEntry> entries = [];

/// Initialize [sharedPreferences].
Future<void> initialize() async {
  if (sharedPreferences != null) return;
  sharedPreferences = await SharedPreferences.getInstance();

  await importEntries();
}

/// Sort entries by timestamp.
Future<void> sortEntries() async {
  await initialize();

  entries.sort(
    (a, b) => b.millisecondsSinceEpoch.compareTo(a.millisecondsSinceEpoch),
  );
}

/// Save existing entries to persistent storage.
Future<void> saveEntries() async {
  await initialize();

  final encodedEntries = entries.map((entry) {
    final json = entry.toJson();
    return jsonEncode(json);
  }).toList();

  await sortEntries();
  await sharedPreferences!.setStringList('entries', encodedEntries);
}

/// Import saved entries from persistent storage.
Future<void> importEntries() async {
  await initialize();

  final entriesJsonStrings = sharedPreferences!.getStringList('entries') ?? [];
  final entriesJson = entriesJsonStrings
      .map(jsonDecode)
      .cast<Map<String, dynamic>>()
      .toList();
  entries = entriesJson.map(ModelEntry.fromJson).toList();
  await sortEntries();
}

/// Add a memantine log entry.
Future<void> addEntry({
  required bool isAlkalineUrine,
  required double dosage,
}) async {
  await initialize();

  final millisecondsSinceEpoch = DateTime.now().millisecondsSinceEpoch;

  final entry = ModelEntry(
    millisecondsSinceEpoch: millisecondsSinceEpoch,
    isAlkalineUrine: isAlkalineUrine,
    dosage: dosage,
  );

  entries.add(entry);
  await sortEntries();
  await saveEntries();
}

/// Delete a memantine log entry.
Future<void> deleteEntry({required int millisecondsSinceEpoch}) async {
  await initialize();

  entries.removeWhere(
    (entry) => entry.millisecondsSinceEpoch == millisecondsSinceEpoch,
  );

  await sortEntries();
  await saveEntries();
}
