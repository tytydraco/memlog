import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:memlog/src/data/home_widget.dart';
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
  await updateHomeWidget();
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
  await updateHomeWidget();
}

/// Add a memantine log entry.
Future<void> addEntry(ModelEntry entry) async {
  await initialize();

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

/// Export entries to clipboard.
Future<void> clipboardExport() async {
  await initialize();
  await sortEntries();

  final entriesJson = entries.map((entry) => entry.toJson()).toList();
  final exportJson = jsonEncode(entriesJson);
  final encoded = base64Encode(utf8.encode(exportJson));

  await Clipboard.setData(ClipboardData(text: encoded));
}

/// Import entries from clipboard.
Future<bool> clipboardImport() async {
  await initialize();

  final clipboardData = await Clipboard.getData('text/plain');
  if (clipboardData == null || clipboardData.text == null) return false;
  final encoded = clipboardData.text;
  final exportJson = utf8.decode(base64Decode(encoded!));

  try {
    final entriesJson = (jsonDecode(exportJson) as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final exportEntries = entriesJson.map(ModelEntry.fromJson).toList();
    entries = exportEntries;

    await saveEntries();
    return true;
  } on Exception catch (_) {
    return false;
  }
}

/// Delete all entries.
Future<void> deleteAllEntries() async {
  entries.clear();
  await saveEntries();
}

/// Get the memantine half life.
Future<double> getHalfLife() async {
  await initialize();
  return sharedPreferences!.getDouble('half_life') ?? 80;
}

/// Set the memantine half life.
Future<void> setHalfLife(double halfLife) async {
  await initialize();
  await sharedPreferences!.setDouble('half_life', halfLife);
}

/// Get the memantine alkaline urine pH clearance reduction factor.
Future<double> getAlkalineFactor() async {
  await initialize();
  return sharedPreferences!.getDouble('alkaline_factor') ?? 80;
}

/// Set the memantine alkaline urine pH clearance reduction factor.
Future<void> setAlkalineFactor(double factor) async {
  await initialize();
  await sharedPreferences!.setDouble('alkaline_factor', factor);
}
