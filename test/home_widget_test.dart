import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memlog/src/data/storage.dart';
import 'package:memlog/src/model/model_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('shares the log with the home screen widget', (tester) async {
    final calls = <Map<Object?, Object?>>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.draco.memlog/widget'),
      (call) async {
        calls.add(call.arguments as Map<Object?, Object?>);
        return null;
      },
    );
    SharedPreferences.setMockInitialValues({'half_life': 60.0});

    await initialize();
    expect(calls.last, {
      'entries': '[]',
      'halfLife': 60.0,
      'alkalineFactor': 80.0,
    });

    final entry = ModelEntry(
      millisecondsSinceEpoch: 1000,
      isAlkalineUrine: true,
      dosage: 10,
    );
    await addEntry(entry);
    expect(jsonDecode(calls.last['entries']! as String), [entry.toJson()]);

    await deleteEntry(millisecondsSinceEpoch: 1000);
    expect(calls.last['entries'], '[]');
  });
}
