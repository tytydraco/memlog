import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:memlog/src/data/storage.dart';

const _channel = MethodChannel('com.draco.memlog/widget');

/// Share the log and settings with the Android home screen widget.
Future<void> updateHomeWidget() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

  await _channel.invokeMethod<void>('update', {
    'entries': jsonEncode(entries.map((entry) => entry.toJson()).toList()),
    'halfLife': await getHalfLife(),
    'alkalineFactor': await getAlkalineFactor(),
  });
}
