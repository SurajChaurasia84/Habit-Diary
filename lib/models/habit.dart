import 'dart:convert';

enum HabitType { boolean, counter, timer, quit }

enum TimeOfDaySlot {
  anytime('Anytime'),
  morning('Morning'),
  afternoon('Afternoon'),
  evening('Evening');

  final String label;
  const TimeOfDaySlot(this.label);
}

class Habit {
  final String id;
  final String name;
  final String description;
  final String icon; // Icon name string
  final int colorValue;
  final DateTime createdAt;
  final List<DateTime> completedDates;
  final String? reminderTime; // e.g., "07:00 AM"
  final List<int>? reminderDays; // 1=Mon, 7=Sun
  final String frequency; // e.g., "Everyday"
  final HabitType type;
  final int targetValue;
  final String unit;
  final TimeOfDaySlot timeSlot;
  final List<int> scheduledDays; // 1=Mon..7=Sun
  final Map<String, int> progressByDate; // yyyy-MM-dd -> progress value
  final List<String> frozenDates; // yyyy-MM-dd

  Habit({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.colorValue,
    required this.createdAt,
    required this.completedDates,
    this.reminderTime,
    this.reminderDays,
    this.frequency = "Everyday",
    this.type = HabitType.boolean,
    this.targetValue = 1,
    this.unit = "",
    this.timeSlot = TimeOfDaySlot.anytime,
    List<int>? scheduledDays,
    Map<String, int>? progressByDate,
    List<String>? frozenDates,
  })  : scheduledDays = scheduledDays ?? const [1, 2, 3, 4, 5, 6, 7],
        progressByDate = progressByDate ?? const {},
        frozenDates = frozenDates ?? const [];

  static String dateKey(DateTime date) =>
      "${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

  bool isCompletedToday() => isCompletedOn(DateTime.now());

  bool isCompletedOn(DateTime date) {
    return completedDates.any((d) =>
        d.year == date.year && d.month == date.month && d.day == date.day);
  }

  bool isScheduledOn(DateTime date) => scheduledDays.contains(date.weekday);

  bool isFrozenOn(DateTime date) => frozenDates.contains(dateKey(date));

  int getProgressOn(DateTime date) {
    if (type == HabitType.counter) {
      return progressByDate[dateKey(date)] ?? (isCompletedOn(date) ? targetValue : 0);
    }
    return isCompletedOn(date) ? targetValue : 0;
  }

  int get currentStreak {
    if (completedDates.isEmpty && frozenDates.isEmpty) return 0;

    int streak = 0;
    DateTime checkDate = DateTime.now();
    checkDate = DateTime(checkDate.year, checkDate.month, checkDate.day);

    if (!isCompletedToday() && !isFrozenOn(checkDate)) {
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    for (int i = 0; i < 3650; i++) {
      if (isCompletedOn(checkDate)) {
        streak++;
      } else if (isFrozenOn(checkDate)) {
        // Frozen day preserves streak without incrementing
      } else if (!isScheduledOn(checkDate)) {
        // Unscheduled day preserves streak
      } else {
        break;
      }
      checkDate = checkDate.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'icon': icon,
      'colorValue': colorValue,
      'createdAt': createdAt.toIso8601String(),
      'completedDates': completedDates.map((d) => d.toIso8601String()).toList(),
      'reminderTime': reminderTime,
      'reminderDays': reminderDays,
      'frequency': frequency,
      'type': type.name,
      'targetValue': targetValue,
      'unit': unit,
      'timeSlot': timeSlot.name,
      'scheduledDays': scheduledDays,
      'progressByDate': progressByDate,
      'frozenDates': frozenDates,
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'],
      name: map['name'],
      description: map['description'],
      icon: map['icon'],
      colorValue: map['colorValue'],
      createdAt: DateTime.parse(map['createdAt']),
      completedDates: (map['completedDates'] as List)
          .map((d) => DateTime.parse(d))
          .toList(),
      reminderTime: map['reminderTime'],
      reminderDays:
          map['reminderDays'] != null ? List<int>.from(map['reminderDays']) : null,
      frequency: map['frequency'] ?? "Everyday",
      type: HabitType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => HabitType.boolean,
      ),
      targetValue: map['targetValue'] ?? 1,
      unit: map['unit'] ?? "",
      timeSlot: TimeOfDaySlot.values.firstWhere(
        (e) => e.name == map['timeSlot'],
        orElse: () => TimeOfDaySlot.anytime,
      ),
      scheduledDays: map['scheduledDays'] != null
          ? List<int>.from(map['scheduledDays'])
          : const [1, 2, 3, 4, 5, 6, 7],
      progressByDate: map['progressByDate'] != null
          ? Map<String, int>.from(map['progressByDate'])
          : const {},
      frozenDates: map['frozenDates'] != null
          ? List<String>.from(map['frozenDates'])
          : const [],
    );
  }

  String toJson() => json.encode(toMap());

  factory Habit.fromJson(String source) => Habit.fromMap(json.decode(source));

  Habit copyWith({
    String? id,
    String? name,
    String? description,
    String? icon,
    int? colorValue,
    DateTime? createdAt,
    List<DateTime>? completedDates,
    String? reminderTime,
    List<int>? reminderDays,
    String? frequency,
    HabitType? type,
    int? targetValue,
    String? unit,
    TimeOfDaySlot? timeSlot,
    List<int>? scheduledDays,
    Map<String, int>? progressByDate,
    List<String>? frozenDates,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt ?? this.createdAt,
      completedDates: completedDates ?? this.completedDates,
      reminderTime: reminderTime ?? this.reminderTime,
      reminderDays: reminderDays ?? this.reminderDays,
      frequency: frequency ?? this.frequency,
      type: type ?? this.type,
      targetValue: targetValue ?? this.targetValue,
      unit: unit ?? this.unit,
      timeSlot: timeSlot ?? this.timeSlot,
      scheduledDays: scheduledDays ?? this.scheduledDays,
      progressByDate: progressByDate ?? this.progressByDate,
      frozenDates: frozenDates ?? this.frozenDates,
    );
  }
}
