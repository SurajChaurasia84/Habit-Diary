import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../theme/app_theme.dart';
import '../utils/icon_utils.dart';
import 'reminder_modal.dart';
import 'timer_modal.dart';

class HabitCard extends StatelessWidget {
  final Habit habit;
  final DateTime? selectedDate;

  const HabitCard({super.key, required this.habit, this.selectedDate});

  @override
  Widget build(BuildContext context) {
    final dateToCheck = selectedDate ?? DateTime.now();
    final isCompleted = habit.isCompletedOn(dateToCheck);
    final progress = habit.getProgressOn(dateToCheck);
    final provider = context.watch<HabitProvider>();
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final canFreezeYesterday = !habit.isCompletedOn(yesterday) &&
        !habit.isFrozenOn(yesterday) &&
        habit.isScheduledOn(yesterday) &&
        habit.completedDates.isNotEmpty &&
        (provider.user?.streakFreezes ?? 0) > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: AppTheme.premiumCardDecoration,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Color(habit.colorValue).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  IconUtils.getIconData(habit.icon),
                  color: Color(habit.colorValue),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            habit.name,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (habit.type == HabitType.quit)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.teal.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              "QUIT",
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.teal),
                            ),
                          ),
                      ],
                    ),
                    Text(
                      habit.type == HabitType.counter
                          ? "$progress / ${habit.targetValue} ${habit.unit}"
                          : (habit.type == HabitType.timer
                              ? "${habit.targetValue} min focus"
                              : habit.description),
                      style: TextStyle(color: AppTheme.subtitleColor, fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Column(
                children: [
                  Row(
                    children: [
                      Image.asset('assets/fire.png', height: 16, width: 16),
                      Text(
                        " ${habit.currentStreak}",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.streakColor),
                      ),
                    ],
                  ),
                  const Text("day streak", style: TextStyle(fontSize: 9, color: AppTheme.streakColor)),
                ],
              ),
              const SizedBox(width: 2),
              IconButton(
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(6),
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => Padding(
                      padding: EdgeInsets.only(
                          bottom: MediaQuery.of(context).viewInsets.bottom),
                      child: ReminderModal(
                        habitName: habit.name,
                        habitIcon: habit.icon,
                        habitColor: habit.colorValue,
                        currentReminder: habit.reminderTime ?? "",
                        currentFrequency: habit.frequency,
                        currentDays: habit.reminderDays,
                        onSave: (time, freq, days) {
                          context.read<HabitProvider>().updateReminder(
                            habit.id,
                            time,
                            days: days,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(time == null ? "Reminder removed!" : "Reminder set for $time"),
                              backgroundColor: time == null ? Colors.redAccent : AppTheme.primaryColor,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
                icon: Icon(
                  habit.reminderTime != null ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
                  color: AppTheme.subtitleColor,
                  size: 22,
                ),
              ),
              if (habit.type == HabitType.timer && !isCompleted)
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                  onPressed: () {
                    if (_isFutureDate(dateToCheck)) {
                      _showFutureWarning(context);
                      return;
                    }
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      isDismissible: false,
                      enableDrag: false,
                      backgroundColor: Colors.transparent,
                      builder: (_) => TimerModal(
                        habit: habit,
                        onCompleted: () {
                          context.read<HabitProvider>().completeTimerHabit(habit.id, date: dateToCheck);
                        },
                      ),
                    );
                  },
                  icon: Icon(Icons.play_circle_fill_rounded, color: Color(habit.colorValue), size: 30),
                )
              else if (habit.type == HabitType.counter)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (_isFutureDate(dateToCheck)) {
                          _showFutureWarning(context);
                          return;
                        }
                        HapticFeedback.selectionClick();
                        context.read<HabitProvider>().incrementHabitProgress(habit.id, date: dateToCheck, delta: -1);
                      },
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.remove, size: 16),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {
                        if (_isFutureDate(dateToCheck)) {
                          _showFutureWarning(context);
                          return;
                        }
                        HapticFeedback.lightImpact();
                        context.read<HabitProvider>().incrementHabitProgress(habit.id, date: dateToCheck, delta: 1);
                      },
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: isCompleted ? Color(habit.colorValue) : Color(habit.colorValue).withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isCompleted ? Icons.check : Icons.add,
                          color: isCompleted ? Colors.white : Color(habit.colorValue),
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                )
              else
                GestureDetector(
                  onTap: () {
                    if (_isFutureDate(dateToCheck)) {
                      _showFutureWarning(context);
                      return;
                    }
                    HapticFeedback.lightImpact();
                    context.read<HabitProvider>().toggleHabitCompletion(habit.id, date: dateToCheck);
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isCompleted ? Color(habit.colorValue) : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Color(habit.colorValue).withValues(alpha: isCompleted ? 1.0 : 0.3),
                        width: 2,
                      ),
                    ),
                    child: isCompleted
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                ),
            ],
          ),
          if (habit.type == HabitType.counter && habit.targetValue > 0) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (progress / habit.targetValue).clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: Color(habit.colorValue).withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(Color(habit.colorValue)),
              ),
            ),
          ],
          if (canFreezeYesterday) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: () async {
                  final ok = await context.read<HabitProvider>().useStreakFreeze(habit.id, yesterday);
                  if (ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("❄️ Streak Freeze applied to yesterday!")),
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.lightBlue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    "❄️ Freeze yesterday to save streak",
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.blue),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _isFutureDate(DateTime dateToCheck) {
    final now = DateTime.now();
    return dateToCheck.isAfter(now) &&
        (dateToCheck.day != now.day || dateToCheck.month != now.month || dateToCheck.year != now.year);
  }

  void _showFutureWarning(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Cannot log habits for future dates!")),
    );
  }
}
