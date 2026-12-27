import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit.dart';
import '../models/user_profile.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../services/home_widget_service.dart';

class HabitProvider with ChangeNotifier {
  final StorageService _storageService = StorageService();
  List<Habit> _habits = [];
  Map<String, DateTime> _unlockedAchievementDates = {};
  Map<String, List<String>> _diaryEntries = {};
  Map<String, String> _moods = {};
  List<Map<String, String>> _customMoods = [];
  final Map<String, int> _activeFocusEnds = {};
  final Map<String, int> _pausedFocusSecs = {};
  UserProfile? _user;
  bool _isLoading = true;
  bool _hasSeenOnboarding = false;
  bool _isSmartReminderEnabled = true;
  int? _recentLevelUp;

  List<Habit> get habits => _habits;
  Map<String, DateTime> get unlockedAchievementDates => _unlockedAchievementDates;
  UserProfile? get user => _user;
  Map<String, List<String>> get diaryEntries => _diaryEntries;
  Map<String, String> get moods => _moods;
  List<Map<String, String>> get customMoods => _customMoods;

  static const List<Map<String, String>> presetMoods = [
    {'key': 'fire', 'emoji': '🔥', 'label': 'Energized'},
    {'key': 'happy', 'emoji': '😊', 'label': 'Happy'},
    {'key': 'okay', 'emoji': '😐', 'label': 'Okay'},
    {'key': 'low', 'emoji': '😔', 'label': 'Low'},
    {'key': 'tired', 'emoji': '😴', 'label': 'Tired'},
  ];

  List<Map<String, String>> get allMoods => [...presetMoods, ..._customMoods];

  Map<String, String>? resolveMood(String? key) {
    if (key == null) return null;
    for (final m in allMoods) {
      if (m['key'] == key) return m;
    }
    return null;
  }
  bool get isLoading => _isLoading;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get isSmartReminderEnabled => _isSmartReminderEnabled;
  int? get recentLevelUp => _recentLevelUp;

  void consumeLevelUp() {
    _recentLevelUp = null;
  }

  int get totalCompletedCount => _habits.fold(0, (sum, h) => sum + h.completedDates.length);
  
  int get currentGlobalStreak {
    if (_habits.isEmpty) return 0;
    // For simplicity, returning the max streak of any habit
    return _habits.map((h) => h.currentStreak).fold(0, (max, streak) => streak > max ? streak : max);
  }

  double get completionRateThisWeek {
    if (_habits.isEmpty) return 0.0;
    
    final now = DateTime.now();
    double totalRatio = 0;
    int daysWithHabits = 0;

    for (int i = 0; i < 7; i++) {
      final date = now.subtract(Duration(days: i));
      final activeHabits = _habits.where((h) {
        final normalizedCreated = DateTime(h.createdAt.year, h.createdAt.month, h.createdAt.day);
        final normalizedDate = DateTime(date.year, date.month, date.day);
        return normalizedCreated.isBefore(normalizedDate) || normalizedCreated.isAtSameMomentAs(normalizedDate);
      }).toList();

      if (activeHabits.isNotEmpty) {
        daysWithHabits++;
        final completedCount = activeHabits.where((h) => h.isCompletedOn(date)).length;
        totalRatio += completedCount / activeHabits.length;
      }
    }

    return daysWithHabits > 0 ? totalRatio / daysWithHabits : 0.0;
  }
  
  static const List<String> levelRanks = [
    "Rookie",      // Level 1
    "Beginner",    // Level 2
    "Apprentice",  // Level 3
    "Challenger",  // Level 4
    "Achiever",    // Level 5
    "Pro",         // Level 6
    "Elite",       // Level 7
    "Master",      // Level 8
    "Legend",      // Level 9
    "Mythic",      // Level 10
  ];

  static const String maxLevelRank = "Grandmaster";

  int get userLevel => _user?.level ?? 1;

  String get userRank {
    final lvl = userLevel;
    if (lvl >= 1 && lvl <= levelRanks.length) {
      return levelRanks[lvl - 1];
    }
    return maxLevelRank; // Level 10+
  }

  double get completionRateThisMonth {
    if (_habits.isEmpty) return 0.0;
    
    final now = DateTime.now();
    final daysInMonthSoFar = now.day;
    double totalRatio = 0;
    int daysWithHabits = 0;

    for (int i = 1; i <= daysInMonthSoFar; i++) {
      final date = DateTime(now.year, now.month, i);
      final activeHabits = _habits.where((h) {
        final normalizedCreated = DateTime(h.createdAt.year, h.createdAt.month, h.createdAt.day);
        final normalizedDate = DateTime(date.year, date.month, date.day);
        return normalizedCreated.isBefore(normalizedDate) || normalizedCreated.isAtSameMomentAs(normalizedDate);
      }).toList();

      if (activeHabits.isNotEmpty) {
        daysWithHabits++;
        final completedCount = activeHabits.where((h) => h.isCompletedOn(date)).length;
        totalRatio += completedCount / activeHabits.length;
      }
    }

    return daysWithHabits > 0 ? totalRatio / daysWithHabits : 0.0;
  }

  HabitProvider() {
    _init();
  }

  Future<void> _init() async {
    try {
      debugPrint("[HabitProvider] Starting fast parallel initialization...");
      final results = await Future.wait([
        _storageService.loadHabits(),
        _storageService.loadAchievementDates(),
        _storageService.loadDiaryEntries(),
        _storageService.loadMoods(),
        _storageService.loadCustomMoods(),
        _storageService.loadUser(),
        SharedPreferences.getInstance(),
      ]);

      _habits = results[0] as List<Habit>;
      _unlockedAchievementDates = results[1] as Map<String, DateTime>;
      _diaryEntries = results[2] as Map<String, List<String>>;
      _moods = results[3] as Map<String, String>;
      _customMoods = results[4] as List<Map<String, String>>;
      _user = results[5] as UserProfile?;
      final prefs = results[6] as SharedPreferences;

      _hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;
      _isSmartReminderEnabled = prefs.getBool('smart_reminders_enabled') ?? true;

      if (_user == null && _hasSeenOnboarding) {
        _user = UserProfile(
          name: "User",
          joinedDate: DateTime.now(),
          level: 1,
        );
        await _storageService.saveUser(_user!);
      }

      if (_habits.isEmpty) {
        _habits = [
          Habit(
            id: const Uuid().v4(),
            name: "Morning Exercise",
            description: "30 minutes",
            icon: "directions_run",
            colorValue: Colors.indigo.toARGB32(),
            createdAt: DateTime.now(),
            completedDates: [],
          ),
          Habit(
            id: const Uuid().v4(),
            name: "Drink Water",
            description: "8 glasses",
            icon: "local_drink",
            colorValue: Colors.blue.toARGB32(),
            createdAt: DateTime.now(),
            completedDates: [],
          ),
        ];
        await _storageService.saveHabits(_habits);
      }

      _checkAchievements();
      await syncPendingFocusCompletions(prefs: prefs, reload: false);
      await refreshFocusStates(notify: false, prefs: prefs, reload: false);
      debugPrint("[HabitProvider] Data initialization successful.");
    } catch (e) {
      debugPrint("[HabitProvider] ERROR during initialization: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
      _syncHomeWidget();
      _scheduleRemindersInBackground();
    }
  }

  void _scheduleRemindersInBackground() {
    if (_isSmartReminderEnabled) {
      _scheduleGlobalSmartReminder();
    }
    for (var habit in _habits) {
      if (habit.reminderTime != null) {
        final timeOfDay = _parseTimeString(habit.reminderTime!);
        if (timeOfDay != null) {
          NotificationService().scheduleNotification(
            id: habit.id.hashCode,
            title: "Time for ${habit.name}! 🚀",
            body: habit.description.isNotEmpty ? habit.description : "Keep up the good work!",
            scheduledTime: timeOfDay,
            days: habit.reminderDays,
          );
        }
      }
    }
  }

  void _checkAchievements() {
    final streak = currentGlobalStreak;
    final total = totalCompletedCount;
    bool changed = false;

    void unlock(String id) {
      if (!_unlockedAchievementDates.containsKey(id)) {
        _unlockedAchievementDates[id] = DateTime.now();
        changed = true;
      }
    }

    if (total >= 1) unlock("first_step");
    if (streak >= 3) unlock("getting_started");
    if (streak >= 7) {
      unlock("consistent");
      unlock("week_warrior");
    }
    if (total >= 50) unlock("dedicated");
    if (streak >= 30) unlock("unstoppable");
    if (total >= 100) unlock("habit_master");
    if (streak >= 100) unlock("legend");

    // On a Roll: All habits completed at least once (simplified) or all today
    if (_habits.isNotEmpty && _habits.every((h) => h.isCompletedOn(DateTime.now()))) {
      unlock("on_a_roll");
    }

    if (changed) {
      _storageService.saveAchievementDates(_unlockedAchievementDates);
    }
  }

  Future<void> addHabit(
    String name,
    String desc,
    String icon,
    int color, {
    HabitType type = HabitType.boolean,
    int targetValue = 1,
    String unit = "",
    TimeOfDaySlot timeSlot = TimeOfDaySlot.anytime,
    List<int> scheduledDays = const [1, 2, 3, 4, 5, 6, 7],
  }) async {
    final habit = Habit(
      id: const Uuid().v4(),
      name: name,
      description: desc,
      icon: icon,
      colorValue: color,
      createdAt: DateTime.now(),
      completedDates: [],
      type: type,
      targetValue: targetValue < 1 ? 1 : targetValue,
      unit: unit,
      timeSlot: timeSlot,
      scheduledDays: scheduledDays,
    );
    _habits.add(habit);
    await _storageService.saveHabits(_habits);
    _checkAchievements();
    _syncHomeWidget();
    notifyListeners();
  }

  Future<void> addHabitTemplatePack(String packId) async {
    final templates = <String, List<Map<String, dynamic>>>{
      'morning': [
        {
          'name': 'Drink Water',
          'desc': 'Start hydrated',
          'icon': 'local_drink',
          'color': Colors.blue.toARGB32(),
          'type': HabitType.counter,
          'target': 8,
          'unit': 'glasses',
          'slot': TimeOfDaySlot.morning,
        },
        {
          'name': 'Morning Stretch',
          'desc': '10 min mobility',
          'icon': 'self_improvement',
          'color': Colors.teal.toARGB32(),
          'type': HabitType.timer,
          'target': 10,
          'unit': 'min',
          'slot': TimeOfDaySlot.morning,
        },
        {
          'name': 'Plan Top 3 Tasks',
          'desc': 'Daily focus',
          'icon': 'check_circle',
          'color': Colors.indigo.toARGB32(),
          'type': HabitType.boolean,
          'target': 1,
          'unit': '',
          'slot': TimeOfDaySlot.morning,
        },
      ],
      'fitness': [
        {
          'name': 'Workout',
          'desc': '30 min training',
          'icon': 'fitness_center',
          'color': Colors.deepOrange.toARGB32(),
          'type': HabitType.timer,
          'target': 30,
          'unit': 'min',
          'slot': TimeOfDaySlot.afternoon,
        },
        {
          'name': '10k Steps',
          'desc': 'Stay active',
          'icon': 'directions_run',
          'color': Colors.green.toARGB32(),
          'type': HabitType.boolean,
          'target': 1,
          'unit': '',
          'slot': TimeOfDaySlot.anytime,
        },
        {
          'name': 'No Junk Food',
          'desc': 'Clean nutrition',
          'icon': 'restaurant',
          'color': Colors.redAccent.toARGB32(),
          'type': HabitType.boolean,
          'target': 1,
          'unit': '',
          'slot': TimeOfDaySlot.anytime,
        },
      ],
      'focus': [
        {
          'name': 'Deep Work',
          'desc': 'Distraction-free block',
          'icon': 'work',
          'color': Colors.indigo.toARGB32(),
          'type': HabitType.timer,
          'target': 25,
          'unit': 'min',
          'slot': TimeOfDaySlot.morning,
        },
        {
          'name': 'Read Book',
          'desc': '20 pages daily',
          'icon': 'menu_book',
          'color': Colors.purple.toARGB32(),
          'type': HabitType.counter,
          'target': 20,
          'unit': 'pages',
          'slot': TimeOfDaySlot.evening,
        },
        {
          'name': 'No Doomscrolling',
          'desc': 'Protect attention',
          'icon': 'bedtime',
          'color': Colors.blueGrey.toARGB32(),
          'type': HabitType.boolean,
          'target': 1,
          'unit': '',
          'slot': TimeOfDaySlot.evening,
        },
      ],
    };

    final items = templates[packId];
    if (items == null) return;

    for (final item in items) {
      final alreadyExists = _habits.any(
        (h) => h.name.toLowerCase() == (item['name'] as String).toLowerCase(),
      );
      if (alreadyExists) continue;
      _habits.add(
        Habit(
          id: const Uuid().v4(),
          name: item['name'] as String,
          description: item['desc'] as String,
          icon: item['icon'] as String,
          colorValue: item['color'] as int,
          createdAt: DateTime.now(),
          completedDates: [],
          type: item['type'] as HabitType,
          targetValue: item['target'] as int,
          unit: item['unit'] as String,
          timeSlot: item['slot'] as TimeOfDaySlot,
        ),
      );
    }
    await _storageService.saveHabits(_habits);
    _checkAchievements();
    _syncHomeWidget();
    notifyListeners();
  }

  Future<void> toggleHabitCompletion(String habitId, {DateTime? date}) async {
    final index = _habits.indexWhere((h) => h.id == habitId);
    if (index != -1) {
      final habit = _habits[index];
      final targetDate = date ?? DateTime.now();
      final normalizedDate = DateTime(targetDate.year, targetDate.month, targetDate.day);
      final key = Habit.dateKey(normalizedDate);

      List<DateTime> completedDates = List.from(habit.completedDates);
      Map<String, int> progressMap = Map.from(habit.progressByDate);
      bool isCompletedOnDate = completedDates.any((d) =>
          d.year == normalizedDate.year && d.month == normalizedDate.month && d.day == normalizedDate.day);

      if (isCompletedOnDate) {
        completedDates.removeWhere((d) =>
            d.year == normalizedDate.year && d.month == normalizedDate.month && d.day == normalizedDate.day);
        if (habit.type == HabitType.counter) {
          progressMap[key] = 0;
        }
        await _awardXp(-15);
      } else {
        completedDates.add(normalizedDate);
        if (habit.type == HabitType.counter) {
          progressMap[key] = habit.targetValue;
        }
        await _awardXp(15);
        await _grantDailyFreezeIfNeeded(normalizedDate);
      }

      _habits[index] = habit.copyWith(
        completedDates: completedDates,
        progressByDate: progressMap,
      );
      notifyListeners();
      await _storageService.saveHabits(_habits);
      _checkAchievements();
      _syncHomeWidget();
    }
  }

  Future<void> incrementHabitProgress(String habitId, {DateTime? date, int delta = 1}) async {
    final index = _habits.indexWhere((h) => h.id == habitId);
    if (index == -1) return;

    final habit = _habits[index];
    final targetDate = date ?? DateTime.now();
    final normalizedDate = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final key = Habit.dateKey(normalizedDate);

    final current = habit.getProgressOn(normalizedDate);
    final next = (current + delta).clamp(0, habit.targetValue);
    if (next == current) return;

    final wasCompleted = habit.isCompletedOn(normalizedDate);
    final nowCompleted = next >= habit.targetValue;

    final progressMap = Map<String, int>.from(habit.progressByDate);
    progressMap[key] = next;

    final completedDates = List<DateTime>.from(habit.completedDates);
    if (!wasCompleted && nowCompleted) {
      completedDates.add(normalizedDate);
      await _awardXp(20);
      await _grantDailyFreezeIfNeeded(normalizedDate);
    } else if (wasCompleted && !nowCompleted) {
      completedDates.removeWhere((d) =>
          d.year == normalizedDate.year && d.month == normalizedDate.month && d.day == normalizedDate.day);
      await _awardXp(-20);
    }

    _habits[index] = habit.copyWith(
      progressByDate: progressMap,
      completedDates: completedDates,
    );
    notifyListeners();
    await _storageService.saveHabits(_habits);
    _checkAchievements();
    _syncHomeWidget();
  }

  String? get runningFocusHabitId {
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final entry in _activeFocusEnds.entries) {
      if (entry.value > now) return entry.key;
    }
    return null;
  }

  int? runningFocusEndMsFor(String habitId) => _activeFocusEnds[habitId];
  bool isHabitFocusRunning(String habitId) {
    final end = _activeFocusEnds[habitId];
    return end != null && end > DateTime.now().millisecondsSinceEpoch;
  }

  bool isHabitFocusPaused(String habitId) => _pausedFocusSecs.containsKey(habitId);

  Future<void> refreshFocusStates({
    bool notify = true,
    SharedPreferences? prefs,
    bool reload = true,
  }) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    if (reload) await p.reload();
    _activeFocusEnds.clear();
    _pausedFocusSecs.clear();
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final h in _habits) {
      final endMs = p.getInt('focus_end_${h.id}');
      final pausedSec = p.getInt('focus_paused_${h.id}');
      if (endMs != null && endMs > now) {
        _activeFocusEnds[h.id] = endMs;
      } else if (pausedSec != null && pausedSec > 0) {
        _pausedFocusSecs[h.id] = pausedSec;
      }
    }
    if (notify) notifyListeners();
  }

  Future<void> syncPendingFocusCompletions({
    SharedPreferences? prefs,
    bool reload = true,
  }) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    if (reload) await p.reload();
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final h in _habits) {
      final pendingDone = p.getBool('focus_completed_pending_${h.id}') == true;
      final endMs = p.getInt('focus_end_${h.id}');
      final expired = endMs != null && endMs <= now;
      if (pendingDone || expired) {
        await p.remove('focus_completed_pending_${h.id}');
        await p.remove('focus_end_${h.id}');
        await p.remove('focus_paused_${h.id}');
        await completeTimerHabit(h.id);
      }
    }
    if (reload) {
      await refreshFocusStates(prefs: p, reload: false);
    }
  }

  Future<void> completeTimerHabit(String habitId, {DateTime? date}) async {
    final index = _habits.indexWhere((h) => h.id == habitId);
    if (index == -1) return;

    final habit = _habits[index];
    final targetDate = date ?? DateTime.now();
    final normalizedDate = DateTime(targetDate.year, targetDate.month, targetDate.day);

    if (habit.isCompletedOn(normalizedDate)) return;

    final completedDates = List<DateTime>.from(habit.completedDates)..add(normalizedDate);
    _habits[index] = habit.copyWith(completedDates: completedDates);
    await _awardXp(25);
    await _grantDailyFreezeIfNeeded(normalizedDate);
    notifyListeners();
    await _storageService.saveHabits(_habits);
    _checkAchievements();
    _syncHomeWidget();
  }

  Future<void> _grantDailyFreezeIfNeeded(DateTime completedDate) async {
    if (_user == null) return;
    final now = DateTime.now();
    final isToday = completedDate.year == now.year &&
        completedDate.month == now.month &&
        completedDate.day == now.day;
    if (!isToday) return;

    final todayKey = Habit.dateKey(now);
    if (_user!.lastFreezeEarnedDate == todayKey) return;

    _user = _user!.copyWith(
      streakFreezes: _user!.streakFreezes + 1,
      lastFreezeEarnedDate: todayKey,
    );
    await _storageService.saveUser(_user!);
  }

  Future<bool> freezeTomorrow(String habitId) async {
    if (_user == null || _user!.streakFreezes <= 0) return false;
    final index = _habits.indexWhere((h) => h.id == habitId);
    if (index == -1) return false;

    final habit = _habits[index];
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final key = Habit.dateKey(tomorrow);
    if (habit.isFrozenOn(tomorrow)) return false;

    final updatedFrozen = List<String>.from(habit.frozenDates)..add(key);
    _habits[index] = habit.copyWith(frozenDates: updatedFrozen);
    final nextFreezes = (_user!.streakFreezes - 1).clamp(0, 999999);
    _user = _user!.copyWith(streakFreezes: nextFreezes);

    await _storageService.saveUser(_user!);
    await _storageService.saveHabits(_habits);
    _syncHomeWidget();
    notifyListeners();
    return true;
  }

  Future<void> _awardXp(int delta) async {
    if (_user == null) return;
    final rawXp = _user!.xp + delta;
    final nextXp = rawXp < 0 ? 0 : rawXp;
    final oldLevel = _user!.level;
    final newLevel = UserProfile.levelForXp(nextXp);
    if (newLevel > oldLevel) {
      _recentLevelUp = newLevel;
    }
    _user = _user!.copyWith(
      xp: nextXp,
      level: newLevel,
    );
    await _storageService.saveUser(_user!);
  }

  Future<void> deleteHabit(String habitId) async {
    _habits.removeWhere((h) => h.id == habitId);
    notifyListeners();
    await _storageService.saveHabits(_habits);
    _checkAchievements();
    _syncHomeWidget();
  }

  Future<void> completeOnboarding(String name) async {
    _user = UserProfile(
      name: name,
      joinedDate: DateTime.now(),
      level: 1,
    );
    await _storageService.saveUser(_user!);
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_onboarding', true);
    _hasSeenOnboarding = true;
    
    notifyListeners();
  }

  Future<void> updateReminder(String habitId, String? time, {List<int>? days}) async {
    debugPrint("[HabitProvider] updateReminder called for $habitId with time: $time");
    final index = _habits.indexWhere((h) => h.id == habitId);
    if (index != -1) {
      final habit = _habits[index];
      
      // Directly creating a new object to ensure null time is respected
      _habits[index] = Habit(
        id: habit.id,
        name: habit.name,
        description: habit.description,
        icon: habit.icon,
        colorValue: habit.colorValue,
        createdAt: habit.createdAt,
        completedDates: habit.completedDates,
        reminderTime: time,
        reminderDays: days,
        frequency: habit.frequency,
      );
      
      // Update UI immediately for "instant" feel
      notifyListeners();
      
      await _storageService.saveHabits(_habits);
      
      if (time != null) {
        final timeOfDay = _parseTimeString(time);
        if (timeOfDay != null) {
          debugPrint("[HabitProvider] Time parsed successfully: ${timeOfDay.hour}:${timeOfDay.minute}");
          await NotificationService().scheduleNotification(
            id: habit.id.hashCode,
            title: "Time for ${habit.name}! 🚀",
            body: habit.description.isNotEmpty ? habit.description : "Keep the streak alive!",
            scheduledTime: timeOfDay,
            days: days,
          );
        } else {
          debugPrint("[HabitProvider] ERROR: Failed to parse time string: $time");
        }
      } else {
        debugPrint("[HabitProvider] Removing reminder for $habitId");
        await NotificationService().cancelNotification(habit.id.hashCode);
      }
      
      notifyListeners();
    }
  }

  TimeOfDay? _parseTimeString(String timeStr) {
    try {
      // Normalize: trim, remove double spaces, and ensure no hidden characters (like non-breaking spaces)
      String cleanTime = timeStr.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
      
      debugPrint("[HabitProvider] Parsing cleaned time: '$cleanTime'");

      // 1. Try 12-hour format with AM/PM (e.g., "07:00 AM", "7:00PM", "12:30 AM")
      final amPmMatch = RegExp(r'(\d+):(\d+)\s*(AM|PM)').firstMatch(cleanTime);
      if (amPmMatch != null) {
        int hour = int.parse(amPmMatch.group(1)!);
        int minute = int.parse(amPmMatch.group(2)!);
        String period = amPmMatch.group(3)!;

        if (period == "PM" && hour < 12) hour += 12;
        if (period == "AM" && hour == 12) hour = 0;
        return TimeOfDay(hour: hour, minute: minute);
      }

      // 2. Try 24-hour format (e.g., "14:30" or "07:00")
      final twentyFourMatch = RegExp(r'(\d+):(\d+)').firstMatch(cleanTime);
      if (twentyFourMatch != null) {
        int hour = int.parse(twentyFourMatch.group(1)!);
        int minute = int.parse(twentyFourMatch.group(2)!);
        if (hour >= 0 && hour < 24 && minute >= 0 && minute < 60) {
          return TimeOfDay(hour: hour, minute: minute);
        }
      }
    } catch (e) {
      debugPrint("[HabitProvider] Parse error for '$timeStr': $e");
    }
    return null;
  }

  Future<void> saveDiaryEntry(DateTime date, String entry) async {
    final dateKey = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    if (!_diaryEntries.containsKey(dateKey)) {
      _diaryEntries[dateKey] = [];
    }
    _diaryEntries[dateKey]!.add(entry);
    await _storageService.saveDiaryEntries(_diaryEntries);
    notifyListeners();
  }

  Future<void> deleteDiaryEntry(DateTime date, int index) async {
    final dateKey = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    if (_diaryEntries.containsKey(dateKey) && index >= 0 && index < _diaryEntries[dateKey]!.length) {
      _diaryEntries[dateKey]!.removeAt(index);
      await _storageService.saveDiaryEntries(_diaryEntries);
      notifyListeners();
    }
  }

  List<String> getDiaryEntries(DateTime date) {
    final dateKey = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    return _diaryEntries[dateKey] ?? [];
  }

  String getLatestDiaryEntry(DateTime date) {
    final entries = getDiaryEntries(date);
    return entries.isNotEmpty ? entries.last : "";
  }

  Future<void> setMood(DateTime date, String mood) async {
    final key = Habit.dateKey(date);
    _moods[key] = mood;
    await _storageService.saveMoods(_moods);
    notifyListeners();
  }

  String? getMood(DateTime date) => _moods[Habit.dateKey(date)];

  Future<String> addCustomMood(String emoji, String label) async {
    final key = 'custom_${DateTime.now().millisecondsSinceEpoch}';
    _customMoods.add({
      'key': key,
      'emoji': emoji.trim(),
      'label': label.trim(),
    });
    await _storageService.saveCustomMoods(_customMoods);
    notifyListeners();
    return key;
  }

  Future<void> deleteCustomMood(String key) async {
    _customMoods.removeWhere((m) => m['key'] == key);
    await _storageService.saveCustomMoods(_customMoods);

    final keysToRemove = _moods.entries
        .where((e) => e.value == key)
        .map((e) => e.key)
        .toList();
    if (keysToRemove.isNotEmpty) {
      for (final dateKey in keysToRemove) {
        _moods.remove(dateKey);
      }
      await _storageService.saveMoods(_moods);
    }
    notifyListeners();
  }

  Map<String, double> get moodCompletionStats {
    if (_habits.isEmpty || _moods.isEmpty) return {};
    final Map<String, List<double>> ratesByMood = {};
    _moods.forEach((dateStr, mood) {
      final parts = dateStr.split('-');
      if (parts.length != 3) return;
      final date = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
      final scheduled = _habits.where((h) => h.isScheduledOn(date)).toList();
      if (scheduled.isEmpty) return;
      final completed = scheduled.where((h) => h.isCompletedOn(date)).length;
      ratesByMood.putIfAbsent(mood, () => []).add((completed / scheduled.length) * 100);
    });
    return ratesByMood.map((k, v) {
      final avg = v.reduce((a, b) => a + b) / v.length;
      return MapEntry(k, avg);
    });
  }

  Map<String, dynamic> getWeeklyReportSummary() {
    final now = DateTime.now();
    int totalPossible = 0;
    int totalDone = 0;
    for (int i = 0; i < 7; i++) {
      final d = now.subtract(Duration(days: i));
      final scheduled = _habits.where((h) => h.isScheduledOn(d)).toList();
      totalPossible += scheduled.length;
      totalDone += scheduled.where((h) => h.isCompletedOn(d)).length;
    }
    final rate = totalPossible == 0 ? 0 : ((totalDone / totalPossible) * 100).round();
    return {
      'completed': totalDone,
      'possible': totalPossible,
      'rate': rate,
      'streak': currentGlobalStreak,
      'level': _user?.level ?? 1,
    };
  }

  void _syncHomeWidget() {
    final now = DateTime.now();
    final todayHabits = _habits.where((h) => h.isScheduledOn(now)).toList();
    final completedToday = todayHabits.where((h) => h.isCompletedOn(now)).length;
    HomeWidgetService.updateWidget(
      completedToday: completedToday,
      totalToday: todayHabits.length,
      globalStreak: currentGlobalStreak,
      level: _user?.level ?? 1,
    );
  }
  Future<void> updateUserProfile(String name, {String? avatarId}) async {
    if (_user != null) {
      _user = _user!.copyWith(
        name: name,
        avatarId: avatarId ?? _user!.avatarId,
      );
      await _storageService.saveUser(_user!);
      notifyListeners();
    }
  }
  Future<void> toggleSmartReminders(bool value) async {
    _isSmartReminderEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('smart_reminders_enabled', value);
    
    if (value) {
      _scheduleGlobalSmartReminder();
    } else {
      // Cancel the global smart reminder (using a fixed ID 9999)
      NotificationService().cancelNotification(9999);
    }
    
    notifyListeners();
  }

  Future<void> _scheduleGlobalSmartReminder() async {
    if (!_isSmartReminderEnabled) return;

    // Check if there are incomplete habits for today
    final now = DateTime.now();
    final hasIncomplete = _habits.any((h) => !h.isCompletedOn(now));

    if (hasIncomplete) {
      await NotificationService().scheduleNotification(
        id: 9999,
        title: "Smart Reminder 🌙",
        body: "You still have habits to complete! Don't break your streak.",
        scheduledTime: const TimeOfDay(hour: 20, minute: 0), // 8:00 PM
      );
      debugPrint("[HabitProvider] Global smart reminder scheduled for 8:00 PM");
    } else {
      debugPrint("[HabitProvider] All habits completed, skipping smart reminder.");
      await NotificationService().cancelNotification(9999);
    }
  }
}