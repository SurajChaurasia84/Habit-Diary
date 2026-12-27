import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'models/habit.dart';
import 'providers/habit_provider.dart';
import 'theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/achievements_screen.dart';
import 'widgets/add_habit_modal.dart';
import 'widgets/timer_modal.dart';
import 'services/notification_service.dart';

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    unawaited(SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]));
    debugPrint("[Main] App starting...");
    
    // Set up release-mode error widget to prevent black screen on crashes
    ErrorWidget.builder = (FlutterErrorDetails details) {
      debugPrint("[Main] Caught UI error: ${details.exception}");
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFFF1F4F8),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFF4B39EF), size: 60),
                  const SizedBox(height: 16),
                  const Text(
                    "Oops! Something went wrong",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF14181B)),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "The app encountered an error. Please try restarting it.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF57636C)),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => SystemNavigator.pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4B39EF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text("Close App"),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    };

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
    );
    
    debugPrint("[Main] Calling runApp immediately...");
    runApp(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => HabitProvider()),
        ],
        child: const LevelUpApp(),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(NotificationService().init());
    });
  } catch (e, stack) {
    debugPrint("[Main] CRITICAL STARTUP ERROR: $e");
    debugPrint(stack.toString());
    // Still try to run the app even if something above failed
    runApp(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => HabitProvider()),
        ],
        child: const LevelUpApp(),
      ),
    );
  }
}

class LevelUpApp extends StatelessWidget {
  const LevelUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<HabitProvider>(
      builder: (context, provider, child) {
        return MaterialApp(
          title: 'Habit Diary',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: provider.isLoading
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : (provider.hasSeenOnboarding ? const MainNavigation() : const OnboardingScreen()),
        );
      },
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  StreamSubscription<String>? _focusTapSub;
  bool _isFocusModalOpen = false;

  static const List<Widget> _pages = [
    HomeScreen(),
    StatsScreen(),
    AchievementsScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _focusTapSub = NotificationService().onFocusNotificationTap.listen(_openFocusModalForHabit);
    NotificationService().waitInit.then((_) {
      if (!mounted) return;
      final pendingId = NotificationService().pendingFocusHabitId;
      if (pendingId != null) {
        _openFocusModalForHabit(pendingId);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<HabitProvider>().syncPendingFocusCompletions();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focusTapSub?.cancel();
    super.dispose();
  }

  void _openFocusModalForHabit(String habitId) {
    if (!mounted || _isFocusModalOpen) return;
    final provider = context.read<HabitProvider>();
    final match = provider.habits.where((h) => h.id == habitId);
    if (match.isEmpty) return;
    final habit = match.first;
    NotificationService().pendingFocusHabitId = null;
    _isFocusModalOpen = true;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => TimerModal(
        habit: habit,
        onCompleted: () => provider.completeTimerHabit(habit.id),
      ),
    ).whenComplete(() {
      if (mounted) {
        setState(() => _isFocusModalOpen = false);
      } else {
        _isFocusModalOpen = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final runningId = provider.runningFocusHabitId;
    Habit? runningHabit;
    if (runningId != null && !_isFocusModalOpen) {
      final matches = provider.habits.where((h) => h.id == runningId);
      if (matches.isNotEmpty) runningHabit = matches.first;
    }

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          _pages[_selectedIndex],
          if (runningHabit != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 108,
              child: _FloatingFocusBar(
                habit: runningHabit,
                endTimeMs: provider.runningFocusEndMsFor(runningHabit.id) ?? 0,
                onTap: () => _openFocusModalForHabit(runningHabit!.id),
                onFinished: () async {
                  await provider.completeTimerHabit(runningHabit!.id);
                  await provider.refreshFocusStates();
                },
              ),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: BottomAppBar(
          shape: const CircularNotchedRectangle(),
          notchMargin: 8.0,
          clipBehavior: Clip.antiAlias,
          elevation: 0,
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          height: 72,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildNavItem(0, Icons.home_rounded, Icons.home_outlined, 'Today'),
              _buildNavItem(1, Icons.bar_chart_rounded, Icons.bar_chart_outlined, 'Stats'),
              const SizedBox(width: 56),
              _buildNavItem(2, Icons.emoji_events_rounded, Icons.emoji_events_outlined, 'Badges'),
              _buildNavItem(3, Icons.person_rounded, Icons.person_outline_rounded, 'Profile'),
            ],
          ),
        ),
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [AppTheme.primaryColor, Color(0xFF6C5CE7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              builder: (context) => const AddHabitModal(),
            );
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          highlightElevation: 0,
          shape: const CircleBorder(),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 32),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildNavItem(int index, IconData activeIcon, IconData inactiveIcon, String label) {
    final isSelected = _selectedIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selectedIndex = index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(horizontal: isSelected ? 14 : 10, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primaryColor.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isSelected ? activeIcon : inactiveIcon,
                color: isSelected ? AppTheme.primaryColor : AppTheme.subtitleColor,
                size: 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppTheme.primaryColor : AppTheme.subtitleColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingFocusBar extends StatefulWidget {
  final Habit habit;
  final int endTimeMs;
  final VoidCallback onTap;
  final VoidCallback onFinished;

  const _FloatingFocusBar({
    required this.habit,
    required this.endTimeMs,
    required this.onTap,
    required this.onFinished,
  });

  @override
  State<_FloatingFocusBar> createState() => _FloatingFocusBarState();
}

class _FloatingFocusBarState extends State<_FloatingFocusBar> {
  Timer? _ticker;
  int _remaining = 0;
  bool _completedTriggered = false;

  @override
  void initState() {
    super.initState();
    _syncRemaining();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _syncRemaining());
  }

  @override
  void didUpdateWidget(covariant _FloatingFocusBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endTimeMs != widget.endTimeMs || oldWidget.habit.id != widget.habit.id) {
      _completedTriggered = false;
      _syncRemaining();
    }
  }

  void _syncRemaining() {
    final rem = ((widget.endTimeMs - DateTime.now().millisecondsSinceEpoch) / 1000).ceil();
    if (rem <= 0) {
      if (!_completedTriggered) {
        _completedTriggered = true;
        _ticker?.cancel();
        widget.onFinished();
      }
      return;
    }
    if (mounted) {
      setState(() => _remaining = rem);
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mins = (_remaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_remaining % 60).toString().padLeft(2, '0');
    final color = Color(widget.habit.colorValue);

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF14181B),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.timer_rounded, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.habit.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const Text(
                    "Focus running • Tap to open",
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "$mins:$secs",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
