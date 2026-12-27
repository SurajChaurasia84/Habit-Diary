package com.lumen.habittracker.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val widgetChannel = "com.lumen.habittracker.app/widget"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, widgetChannel)
            .setMethodCallHandler { call, result ->
                if (call.method == "updateWidget") {
                    val completedToday = call.argument<Int>("completedToday") ?: 0
                    val totalToday = call.argument<Int>("totalToday") ?: 0
                    val globalStreak = call.argument<Int>("globalStreak") ?: 0
                    val level = call.argument<Int>("level") ?: 1
                    HabitWidgetProvider.saveAndUpdate(
                        this,
                        completedToday,
                        totalToday,
                        globalStreak,
                        level
                    )
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }
}
