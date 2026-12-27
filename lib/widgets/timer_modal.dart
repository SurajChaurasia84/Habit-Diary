import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

class TimerModal extends StatefulWidget {
  final Habit habit;
  final VoidCallback onCompleted;

  const TimerModal({
    super.key,
    required this.habit,
    required this.onCompleted,
  });

  @override
  State<TimerModal> createState() => _TimerModalState();
}

class _TimerModalState extends State<TimerModal> with WidgetsBindingObserver {
  late int _totalSeconds;
  late int _remainingSeconds;
  Timer? _timer;
  StreamSubscription<FocusActionEvent>? _actionSub;
  bool _isRunning = false;

  String get _endKey => 'focus_end_${widget.habit.id}';
  String get _pausedKey => 'focus_paused_${widget.habit.id}';
  String get _pendingDoneKey => 'focus_completed_pending_${widget.habit.id}';
  int get _totalMinutes => widget.habit.targetValue > 0 ? widget.habit.targetValue : 10;
  String get _userName => context.read<HabitProvider>().user?.name ?? 'Champion';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _totalSeconds = _totalMinutes * 60;
    _remainingSeconds = _totalSeconds;
    _actionSub = NotificationService().onFocusAction.listen(_onNotificationAction);
    _restoreTimerState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _restoreTimerState();
    }
  }

  void _onNotificationAction(FocusActionEvent event) {
    if (!mounted || event.habitId != widget.habit.id) return;
    if (event.actionId == 'focus_pause') {
      _timer?.cancel();
      setState(() => _isRunning = false);
      _restoreTimerState();
    } else if (event.actionId == 'focus_resume') {
      _restoreTimerState();
    } else if (event.actionId == 'focus_reset') {
      _timer?.cancel();
      setState(() {
        _isRunning = false;
        _remainingSeconds = _totalSeconds;
      });
    } else if (event.actionId == 'focus_finish') {
      _timer?.cancel();
      SharedPreferences.getInstance().then((p) => p.remove(_pendingDoneKey));
      HapticFeedback.mediumImpact();
      widget.onCompleted();
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _restoreTimerState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    if (prefs.getBool(_pendingDoneKey) == true) {
      await prefs.remove(_pendingDoneKey);
      _timer?.cancel();
      if (mounted) {
        widget.onCompleted();
        Navigator.pop(context);
      }
      return;
    }

    final endMs = prefs.getInt(_endKey);
    final pausedSec = prefs.getInt(_pausedKey);

    if (endMs != null) {
      final remaining = ((endMs - DateTime.now().millisecondsSinceEpoch) / 1000).ceil();
      if (remaining <= 0) {
        await _clearTimerState();
        _timer?.cancel();
        if (mounted) {
          HapticFeedback.heavyImpact();
          NotificationService().showFocusCompletedNotification(
            habitId: widget.habit.id,
            habitName: widget.habit.name,
            userName: _userName,
            minutes: _totalMinutes,
          );
          widget.onCompleted();
          Navigator.pop(context);
        }
        return;
      }
      if (mounted) {
        setState(() {
          _remainingSeconds = remaining;
          _isRunning = true;
        });
        _startTicker();
      }
    } else if (pausedSec != null && pausedSec > 0 && pausedSec <= _totalSeconds) {
      _timer?.cancel();
      if (mounted) {
        setState(() {
          _isRunning = false;
          _remainingSeconds = pausedSec;
        });
      }
    } else {
      _timer?.cancel();
      if (mounted) {
        setState(() {
          _isRunning = false;
          _remainingSeconds = _totalSeconds;
        });
      }
    }
  }

  Future<void> _saveRunningState() async {
    final prefs = await SharedPreferences.getInstance();
    final endMs = DateTime.now().millisecondsSinceEpoch + (_remainingSeconds * 1000);
    await prefs.setInt(_endKey, endMs);
    await prefs.remove(_pausedKey);
    await prefs.setString('focus_name_${widget.habit.id}', widget.habit.name);
    await prefs.setInt('focus_total_${widget.habit.id}', _totalMinutes);
    await prefs.setString('focus_user_name', _userName);
    if (mounted) {
      context.read<HabitProvider>().refreshFocusStates();
    }
    NotificationService().showOngoingFocusNotification(
      habitId: widget.habit.id,
      habitName: widget.habit.name,
      userName: _userName,
      totalMinutes: _totalMinutes,
      endTimeMs: endMs,
    );
  }

  Future<void> _savePausedState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_endKey);
    await prefs.setInt(_pausedKey, _remainingSeconds);
    if (mounted) {
      context.read<HabitProvider>().refreshFocusStates();
    }
    await NotificationService().cancelScheduledFocusCompletion();
    NotificationService().showPausedFocusNotification(
      habitId: widget.habit.id,
      habitName: widget.habit.name,
      remainingSeconds: _remainingSeconds,
    );
  }

  Future<void> _clearTimerState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_endKey);
    await prefs.remove(_pausedKey);
    await prefs.remove(_pendingDoneKey);
    if (mounted) {
      context.read<HabitProvider>().refreshFocusStates();
    }
    NotificationService().cancelFocusNotification();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _actionSub?.cancel();
    super.dispose();
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _clearTimerState();
        HapticFeedback.heavyImpact();
        NotificationService().showFocusCompletedNotification(
          habitId: widget.habit.id,
          habitName: widget.habit.name,
          userName: _userName,
          minutes: _totalMinutes,
        );
        widget.onCompleted();
        if (mounted) Navigator.pop(context);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      _savePausedState();
    } else {
      setState(() => _isRunning = true);
      _saveRunningState();
      _startTicker();
    }
  }

  void _resetTimer() {
    _timer?.cancel();
    _clearTimerState();
    setState(() {
      _isRunning = false;
      _remainingSeconds = _totalSeconds;
    });
  }

  String _formatDuration(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final progress = 1.0 - (_remainingSeconds / _totalSeconds);
    final habitColor = Color(widget.habit.colorValue);

    return PopScope(
      canPop: !_isRunning,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isRunning) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Focus Mode active — pause or tap Close to minimize")),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.habit.name,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Focus Session (${widget.habit.targetValue} min)",
                      style: TextStyle(color: AppTheme.subtitleColor, fontSize: 13),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: 190,
            height: 190,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 190,
                  height: 190,
                  child: CircularProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    strokeWidth: 10,
                    backgroundColor: habitColor.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(habitColor),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatDuration(_remainingSeconds),
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    Text(
                      _isRunning ? "Stay focused" : "Ready",
                      style: TextStyle(color: AppTheme.subtitleColor, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              IconButton(
                onPressed: _resetTimer,
                icon: const Icon(Icons.refresh_rounded),
                tooltip: "Reset",
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _toggleTimer,
                  icon: Icon(_isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  label: Text(_isRunning ? "Pause" : "Start Focus"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: habitColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  _timer?.cancel();
                  _clearTimerState();
                  HapticFeedback.mediumImpact();
                  NotificationService().showFocusCompletedNotification(
                    habitId: widget.habit.id,
                    habitName: widget.habit.name,
                    userName: _userName,
                    minutes: _totalMinutes,
                  );
                  widget.onCompleted();
                  Navigator.pop(context);
                },
                child: const Text("Finish"),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
      ),
    );
  }
}
