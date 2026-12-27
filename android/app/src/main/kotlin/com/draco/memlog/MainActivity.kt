package com.draco.memlog

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.draco.memlog/widget")
            .setMethodCallHandler { call, result ->
                if (call.method != "update") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                WidgetData(
                    entriesJson = call.argument<String>("entries")!!,
                    halfLife = call.argument<Double>("halfLife")!!,
                    alkalineFactor = call.argument<Double>("alkalineFactor")!!,
                ).save(this)
                BloodLevelWidget.updateAll(this)
                result.success(null)
            }
    }
}
