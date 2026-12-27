import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:flutter/material.dart';

class FocusActionEvent {
  final String actionId;
  final String habitId;
  const FocusActionEvent(this.actionId, this.habitId);
}

@pragma('vm:entry-point')
Future<void> notificationBackgroundActionHandler(NotificationResponse details) async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().ensureBackgroundInit();
  await NotificationService().handleNotificationResponse(details, fromBackground: true);
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  final Completer<void> _initCompleter = Completer<void>();
  final StreamController<String> _focusTapController = StreamController<String>.broadcast();
  final StreamController<FocusActionEvent> _focusActionController =
      StreamController<FocusActionEvent>.broadcast();
  String? pendingFocusHabitId;

  Future<void> get waitInit => _initCompleter.future;
  Stream<String> get onFocusNotificationTap => _focusTapController.stream;
  Stream<FocusActionEvent> get onFocusAction => _focusActionController.stream;

  Future<void> ensureBackgroundInit() async {
    if (_initCompleter.isCompleted) return;
    try {
      tz.initializeTimeZones();
      const androidSettings = AndroidInitializationSettings('ic_stat_foreground');
      const iosSettings = DarwinInitializationSettings();
      const initializationSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );
      await _notificationsPlugin.initialize(settings: initializationSettings);
    } catch (e) {
      debugPrint("[NotificationService] Background init error: $e");
    } finally {
      if (!_initCompleter.isCompleted) {
        _initCompleter.complete();
      }
    }
  }

  Future<void> init() async {
    try {
      debugPrint("[NotificationService] Starting initialization...");
      tz.initializeTimeZones();

      // IMPORTANT: Request permissions FIRST so the popup shows up immediately
      // before any potentially slow timezone operations.
      try {
        final androidPlugin = _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        if (androidPlugin != null) {
          await androidPlugin.requestNotificationsPermission();
          await androidPlugin.requestExactAlarmsPermission();
          debugPrint("[NotificationService] Permissions requested successfully.");
        }
      } catch (e) {
        debugPrint("[NotificationService] Error requesting permissions: $e");
      }
      
      const androidSettings = AndroidInitializationSettings('ic_stat_foreground');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initializationSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notificationsPlugin.initialize(
        settings: initializationSettings,
        onDidReceiveNotificationResponse: (details) {
          handleNotificationResponse(details);
        },
        onDidReceiveBackgroundNotificationResponse: notificationBackgroundActionHandler,
      );

      final launchDetails = await _notificationsPlugin.getNotificationAppLaunchDetails();
      final launchPayload = launchDetails?.notificationResponse?.payload;
      if (launchDetails?.didNotificationLaunchApp == true &&
          launchPayload != null &&
          launchPayload.startsWith('focus:')) {
        pendingFocusHabitId = launchPayload.substring(6);
      }
      
      debugPrint("[NotificationService] Plugin initialized. Now setting up timezone...");

      try {
        // Add a small timeout to timezone lookup as it can hang in release builds
        final tzInfo = await FlutterTimezone.getLocalTimezone().timeout(
          const Duration(seconds: 2),
          onTimeout: () => throw TimeoutException("Timezone lookup timed out"),
        );
        final String tzName = tzInfo.identifier;
        debugPrint("[NotificationService] Platform timezone: $tzName");
        
        try {
          tz.setLocalLocation(tz.getLocation(tzName));
          debugPrint("[NotificationService] Timezone set to: $tzName");
        } catch (e) {
          debugPrint("[NotificationService] Location '$tzName' not found, falling back to UTC");
          tz.setLocalLocation(tz.getLocation('UTC'));
        }
      } catch (e) {
        debugPrint("[NotificationService] Error/Timeout getting local timezone: $e. Falling back to UTC.");
        tz.setLocalLocation(tz.getLocation('UTC'));
      }
      
      debugPrint("[NotificationService] Initialization and permissions complete.");
      
    } catch (e) {
      debugPrint("[NotificationService] CRITICAL ERROR during init: $e");
    } finally {
      if (!_initCompleter.isCompleted) {
        _initCompleter.complete();
      }
    }
  }


  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required TimeOfDay scheduledTime,
    List<int>? days,
  }) async {
    await waitInit;
    await cancelNotification(id);

    final notificationDays = (days == null || days.isEmpty) ? [1, 2, 3, 4, 5, 6, 7] : days;

    for (var day in notificationDays) {
      final now = DateTime.now();
      var scheduledDate = DateTime(now.year, now.month, now.day, scheduledTime.hour, scheduledTime.minute);
      
      while (scheduledDate.weekday != day) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 7));
      }

      final tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);
      final uniqueId = (id.abs() % 1000000) * 10 + day;

      debugPrint("[NotificationService] Scheduling ID: $uniqueId for $scheduledDate (Local)");

      try {
        await _notificationsPlugin.zonedSchedule(
          id: uniqueId,
          title: title,
          body: body,
          scheduledDate: tzScheduledDate,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              'habit_reminders_final_v1',
              'Habit Reminders',
              channelDescription: 'Notifications for your daily habits',
              importance: Importance.max,
              priority: Priority.high,
              icon: 'ic_stat_foreground',
              showWhen: true,
              styleInformation: BigTextStyleInformation(body, contentTitle: title),
              category: AndroidNotificationCategory.reminder,
              visibility: NotificationVisibility.public,
            ),
            iOS: const DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
        debugPrint("[NotificationService] SUCCESS: Scheduled ID: $uniqueId for $tzScheduledDate");
      } catch (e) {
        debugPrint("[NotificationService] ERROR scheduling ID $uniqueId: $e");
        // Fallback to non-exact if exact fails (common on Android 14 if permission missing)
        try {
          await _notificationsPlugin.zonedSchedule(
            id: uniqueId,
            title: title,
            body: body,
            scheduledDate: tzScheduledDate,
            notificationDetails: NotificationDetails(
              android: AndroidNotificationDetails(
                'habit_reminders_final_v1',
                'Habit Reminders',
                importance: Importance.max,
                priority: Priority.high,
                icon: 'ic_stat_foreground',
                styleInformation: BigTextStyleInformation(body, contentTitle: title),
              ),
              iOS: const DarwinNotificationDetails(),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
          debugPrint("[NotificationService] SUCCESS: Scheduled ID: $uniqueId using INEXACT fallback");
        } catch (e2) {
          debugPrint("[NotificationService] CRITICAL ERROR: Fallback also failed: $e2");
        }
      }
    }
  }

  Future<void> openAlarmSettings() async {
    await waitInit;
    final androidPlugin = _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      final isGranted = await androidPlugin.requestExactAlarmsPermission();
      debugPrint("[NotificationService] Exact Alarms Permission: $isGranted");
    }
  }

  Future<void> cancelNotification(int id) async {
    await waitInit;
    final baseId = (id.abs() % 1000000) * 10;
    for (int day = 1; day <= 7; day++) {
      await _notificationsPlugin.cancel(id: baseId + day);
    }
  }

  static const int _focusNotificationId = 88888;
  static const int _focusCompleteNotificationId = 88889;

  Future<void> handleNotificationResponse(
    NotificationResponse details, {
    bool fromBackground = false,
  }) async {
    final payload = details.payload;
    if (payload == null || !payload.startsWith('focus:')) return;
    final habitId = payload.substring(6);
    final actionId = details.actionId;

    if (actionId == null || actionId.isEmpty) {
      if (!fromBackground) {
        pendingFocusHabitId = habitId;
        _focusTapController.add(habitId);
      }
      return;
    }

    await _processFocusAction(actionId, habitId, fromBackground: fromBackground);
  }

  Future<void> _processFocusAction(
    String actionId,
    String habitId, {
    bool fromBackground = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final endKey = 'focus_end_$habitId';
    final pausedKey = 'focus_paused_$habitId';
    final pendingDoneKey = 'focus_completed_pending_$habitId';
    final habitName = prefs.getString('focus_name_$habitId') ?? 'Focus';
    final totalMin = prefs.getInt('focus_total_$habitId') ?? 10;
    final userName = prefs.getString('focus_user_name') ?? 'Champion';

    if (actionId == 'focus_pause') {
      final endMs = prefs.getInt(endKey);
      final remaining = endMs != null
          ? ((endMs - DateTime.now().millisecondsSinceEpoch) / 1000)
              .ceil()
              .clamp(1, totalMin * 60)
          : (prefs.getInt(pausedKey) ?? (totalMin * 60));
      await prefs.remove(endKey);
      await prefs.setInt(pausedKey, remaining);
      await cancelScheduledFocusCompletion();
      await showPausedFocusNotification(
        habitId: habitId,
        habitName: habitName,
        remainingSeconds: remaining,
      );
    } else if (actionId == 'focus_resume') {
      final pausedSec = prefs.getInt(pausedKey) ?? (totalMin * 60);
      final newEndMs = DateTime.now().millisecondsSinceEpoch + (pausedSec * 1000);
      await prefs.setInt(endKey, newEndMs);
      await prefs.remove(pausedKey);
      await showOngoingFocusNotification(
        habitId: habitId,
        habitName: habitName,
        userName: userName,
        totalMinutes: totalMin,
        endTimeMs: newEndMs,
      );
    } else if (actionId == 'focus_reset') {
      await prefs.remove(endKey);
      await prefs.remove(pausedKey);
      await prefs.remove(pendingDoneKey);
      await cancelFocusNotification();
    } else if (actionId == 'focus_finish') {
      await prefs.remove(endKey);
      await prefs.remove(pausedKey);
      await prefs.setBool(pendingDoneKey, true);
      await cancelFocusNotification();
      await showFocusCompletedNotification(
        habitId: habitId,
        habitName: habitName,
        userName: userName,
        minutes: totalMin,
      );
    }

    if (!fromBackground) {
      _focusActionController.add(FocusActionEvent(actionId, habitId));
    }
  }

  String buildCompletionMessage({
    required String userName,
    required String habitName,
    required int minutes,
  }) {
    final name = userName.trim().isEmpty ? 'Champion' : userName.trim();
    final presets = [
      "$name! You focused on $habitName for $minutes min. Great discipline! 🔥",
      "Well done, $name! $minutes min of $habitName completed — keep building momentum. ⭐",
      "$name, you crushed a $minutes min $habitName session! Keep your streak alive! 🚀",
      "Awesome focus, $name! $minutes min invested in $habitName today. 💪",
      "Session complete! $name, your $minutes min of $habitName just leveled you up. ✨",
      "Way to go, $name! $minutes min of uninterrupted $habitName — consistency wins! 🏆",
    ];
    final idx = (habitName.hashCode.abs() + minutes) % presets.length;
    return presets[idx];
  }

  Future<void> showOngoingFocusNotification({
    required String habitId,
    required String habitName,
    required String userName,
    required int totalMinutes,
    required int endTimeMs,
  }) async {
    if (!_initCompleter.isCompleted) {
      try {
        await waitInit;
      } catch (_) {}
    }
    try {
      final remainingMs =
          (endTimeMs - DateTime.now().millisecondsSinceEpoch).clamp(1000, 86400000);
      await _notificationsPlugin.show(
        id: _focusNotificationId,
        title: 'Focusing: $habitName',
        body: 'Tap to open Focus Timer',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'focus_timer_channel_v1',
            'Focus Timer',
            channelDescription: 'Live countdown for active focus sessions',
            importance: Importance.low,
            priority: Priority.low,
            ongoing: true,
            autoCancel: false,
            onlyAlertOnce: true,
            usesChronometer: true,
            chronometerCountDown: true,
            when: endTimeMs,
            timeoutAfter: remainingMs,
            showWhen: true,
            icon: 'ic_stat_foreground',
            category: AndroidNotificationCategory.progress,
            visibility: NotificationVisibility.public,
            actions: const [
              AndroidNotificationAction(
                'focus_pause',
                'Pause',
                cancelNotification: false,
                showsUserInterface: false,
              ),
              AndroidNotificationAction(
                'focus_reset',
                'Reset',
                cancelNotification: true,
                showsUserInterface: false,
              ),
              AndroidNotificationAction(
                'focus_finish',
                'Finish',
                cancelNotification: true,
                showsUserInterface: false,
              ),
            ],
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: 'focus:$habitId',
      );
      await _scheduleFocusCompletion(
        habitId: habitId,
        habitName: habitName,
        userName: userName,
        minutes: totalMinutes,
        endTimeMs: endTimeMs,
      );
    } catch (e) {
      debugPrint("[NotificationService] Error showing focus notification: $e");
    }
  }

  Future<void> showPausedFocusNotification({
    required String habitId,
    required String habitName,
    required int remainingSeconds,
  }) async {
    final mins = (remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (remainingSeconds % 60).toString().padLeft(2, '0');
    try {
      await _notificationsPlugin.show(
        id: _focusNotificationId,
        title: 'Paused: $habitName ($mins:$secs left)',
        body: 'Swipe to dismiss or tap Resume',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'focus_timer_channel_v1',
            'Focus Timer',
            channelDescription: 'Live countdown for active focus sessions',
            importance: Importance.low,
            priority: Priority.low,
            ongoing: false,
            autoCancel: true,
            onlyAlertOnce: true,
            icon: 'ic_stat_foreground',
            category: AndroidNotificationCategory.progress,
            visibility: NotificationVisibility.public,
            actions: [
              AndroidNotificationAction(
                'focus_resume',
                'Resume',
                cancelNotification: false,
                showsUserInterface: false,
              ),
              AndroidNotificationAction(
                'focus_reset',
                'Reset',
                cancelNotification: true,
                showsUserInterface: false,
              ),
              AndroidNotificationAction(
                'focus_finish',
                'Finish',
                cancelNotification: true,
                showsUserInterface: false,
              ),
            ],
          ),
          iOS: DarwinNotificationDetails(),
        ),
        payload: 'focus:$habitId',
      );
    } catch (e) {
      debugPrint("[NotificationService] Error showing paused notification: $e");
    }
  }

  Future<void> _scheduleFocusCompletion({
    required String habitId,
    required String habitName,
    required String userName,
    required int minutes,
    required int endTimeMs,
  }) async {
    await cancelScheduledFocusCompletion();
    final scheduled = tz.TZDateTime.fromMillisecondsSinceEpoch(tz.local, endTimeMs);
    if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) return;
    final body = buildCompletionMessage(
      userName: userName,
      habitName: habitName,
      minutes: minutes,
    );
    try {
      await _notificationsPlugin.zonedSchedule(
        id: _focusCompleteNotificationId,
        title: 'Completed: $habitName ✅',
        body: body,
        scheduledDate: scheduled,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'habit_reminders_final_v1',
            'Habit Reminders',
            channelDescription: 'Notifications for your daily habits',
            importance: Importance.max,
            priority: Priority.high,
            ongoing: false,
            autoCancel: true,
            icon: 'ic_stat_foreground',
            styleInformation: BigTextStyleInformation(
              body,
              contentTitle: 'Completed: $habitName ✅',
            ),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'focus:$habitId',
      );
    } catch (e) {
      debugPrint("[NotificationService] Exact schedule failed, using inexact: $e");
      try {
        await _notificationsPlugin.zonedSchedule(
          id: _focusCompleteNotificationId,
          title: 'Completed: $habitName ✅',
          body: body,
          scheduledDate: scheduled,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              'habit_reminders_final_v1',
              'Habit Reminders',
              channelDescription: 'Notifications for your daily habits',
              importance: Importance.max,
              priority: Priority.high,
              ongoing: false,
              autoCancel: true,
              icon: 'ic_stat_foreground',
              styleInformation: BigTextStyleInformation(
                body,
                contentTitle: 'Completed: $habitName ✅',
              ),
            ),
            iOS: const DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: 'focus:$habitId',
        );
      } catch (e2) {
        debugPrint("[NotificationService] Error scheduling focus completion: $e2");
      }
    }
  }

  Future<void> showFocusCompletedNotification({
    required String habitId,
    required String habitName,
    required String userName,
    required int minutes,
  }) async {
    await cancelFocusNotification();
    final body = buildCompletionMessage(
      userName: userName,
      habitName: habitName,
      minutes: minutes,
    );
    try {
      await _notificationsPlugin.show(
        id: _focusCompleteNotificationId,
        title: 'Completed: $habitName ✅',
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'habit_reminders_final_v1',
            'Habit Reminders',
            channelDescription: 'Notifications for your daily habits',
            importance: Importance.max,
            priority: Priority.high,
            ongoing: false,
            autoCancel: true,
            icon: 'ic_stat_foreground',
            styleInformation: BigTextStyleInformation(
              body,
              contentTitle: 'Completed: $habitName ✅',
            ),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: 'focus:$habitId',
      );
    } catch (e) {
      debugPrint("[NotificationService] Error showing completion notification: $e");
    }
  }

  Future<void> cancelScheduledFocusCompletion() async {
    await _notificationsPlugin.cancel(id: _focusCompleteNotificationId);
  }

  Future<void> cancelFocusNotification() async {
    await _notificationsPlugin.cancel(id: _focusNotificationId);
    await _notificationsPlugin.cancel(id: _focusCompleteNotificationId);
  }

  Future<void> cancelAllNotifications() async {
    await waitInit;
    await _notificationsPlugin.cancelAll();
  }
}
