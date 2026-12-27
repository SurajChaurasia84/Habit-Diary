import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class HomeWidgetService {
  static const MethodChannel _channel = MethodChannel('com.lumen.habittracker.app/widget');

  static Future<void> updateWidget({
    required int completedToday,
    required int totalToday,
    required int globalStreak,
    required int level,
  }) async {
    try {
      await _channel.invokeMethod('updateWidget', {
        'completedToday': completedToday,
        'totalToday': totalToday,
        'globalStreak': globalStreak,
        'level': level,
      });
    } catch (e) {
      debugPrint('[HomeWidgetService] Widget update skipped: $e');
    }
  }
}
