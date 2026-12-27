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
    final isTimerPaused = provider.isHabitFocusPaused(habit.id);
    final isTimerRunning = provider.isHabitFocusRunning(habit.id);
    final subtitleText = habit.type == HabitType.counter
        ? "$progress / ${habit.targetValue} ${habit.unit}".trim()
        : (habit.type == HabitType.timer
            ? "${habit.targetValue} min focus"
            : habit.description.trim());
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final isFrozen = habit.isFrozenOn(tomorrow) || habit.isFrozenOn(DateTime.now());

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
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      habit.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitleText.isNotEmpty)
                      Text(
                        subtitleText,
                        style: TextStyle(color: AppTheme.subtitleColor, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 50,
                child: GestureDetector(
                  onTap: () => _showFreezeModal(context, habit),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Image.asset('assets/fire.png', height: 18, width: 18),
                              if (isFrozen)
                                Positioned(
                                  top: -4,
                                  right: -4,
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0EA5E9),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 1.2),
                                    ),
                                    child: const Icon(
                                      Icons.ac_unit_rounded,
                                      size: 8,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "${habit.currentStreak}",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: isFrozen ? const Color(0xFF0EA5E9) : AppTheme.streakColor,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        isFrozen ? "frozen" : "day streak",
                        style: TextStyle(
                          fontSize: 9,
                          color: isFrozen ? const Color(0xFF0EA5E9) : AppTheme.streakColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                width: 32,
                height: 32,
                child: IconButton(
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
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
              ),
              const SizedBox(width: 6),
              if (habit.type == HabitType.timer && !isCompleted)
                GestureDetector(
                  onTap: () {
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
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isTimerPaused
                          ? Color(habit.colorValue).withValues(alpha: 0.15)
                          : Color(habit.colorValue),
                      shape: BoxShape.circle,
                      border: isTimerPaused
                          ? Border.all(color: Color(habit.colorValue), width: 2)
                          : null,
                    ),
                    child: Icon(
                      isTimerPaused
                          ? Icons.pause_rounded
                          : (isTimerRunning
                              ? Icons.timer_rounded
                              : Icons.play_arrow_rounded),
                      color: isTimerPaused
                          ? Color(habit.colorValue)
                          : Colors.white,
                      size: 18,
                    ),
                  ),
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
        ],
      ),
    );
  }

  void _showFreezeModal(BuildContext context, Habit habit) {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final isFrozen = habit.isFrozenOn(tomorrow);
    final freezesLeft = context.read<HabitProvider>().user?.streakFreezes ?? 0;
    bool confirming = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0EA5E9).withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Image.asset('assets/fire.png', height: 38, width: 38),
                      ),
                      Positioned(
                        bottom: -2,
                        right: -2,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0EA5E9),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.shield_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0EA5E9).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.ac_unit_rounded, size: 15, color: Color(0xFF0EA5E9)),
                        const SizedBox(width: 5),
                        Text(
                          "$freezesLeft Freezes left",
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0EA5E9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    habit.name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isFrozen
                        ? "Tomorrow is already frozen for this habit."
                        : (freezesLeft <= 0
                            ? "No freezes left — complete a habit today to earn +1!"
                            : "Freeze streak for tomorrow"),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: AppTheme.subtitleColor),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: (isFrozen || freezesLeft <= 0)
                                ? null
                                : () {
                                    setModalState(() => confirming = !confirming);
                                  },
                            icon: const Icon(Icons.ac_unit_rounded),
                            label: Text(
                              isFrozen ? "Frozen" : "Freeze",
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: confirming
                                  ? const Color(0xFFF1F4F8)
                                  : const Color(0xFF0EA5E9),
                              foregroundColor: confirming
                                  ? const Color(0xFF14181B)
                                  : Colors.white,
                              elevation: confirming ? 0 : 2,
                              minimumSize: const Size.fromHeight(50),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                          ),
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          child: confirming
                              ? Padding(
                                  padding: const EdgeInsets.only(left: 10),
                                  child: SizedBox(
                                    height: 50,
                                    child: ElevatedButton.icon(
                                      onPressed: () async {
                                        final ok = await context
                                            .read<HabitProvider>()
                                            .freezeTomorrow(habit.id);
                                        if (ctx.mounted) Navigator.pop(ctx);
                                        if (ok && context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  "❄️ ${habit.name} streak frozen for tomorrow!"),
                                            ),
                                          );
                                        }
                                      },
                                      icon: const Icon(Icons.ac_unit_rounded, size: 18),
                                      label: const Text(
                                        "Use 1",
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF0EA5E9),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 20),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
