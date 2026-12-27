import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/habit_provider.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import '../utils/avatar_presets.dart';
import '../widgets/level_roadmap_modal.dart';
import '../widgets/mood_picker.dart';
import 'achievements_screen.dart';
import 'personal_info_screen.dart';
import 'reminder_settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<HabitProvider>(
        builder: (context, provider, child) {
          final user = provider.user;
          if (user == null) return const Center(child: CircularProgressIndicator());

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  _buildUserCard(context, user, provider),
                  const SizedBox(height: 24),
                  _buildStatsGrid(provider),
                  const SizedBox(height: 24),
                  _buildAchievementBanner(context),
                  const SizedBox(height: 24),
                  _buildSettingsList(context),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildUserCard(BuildContext context, UserProfile user, HabitProvider provider) {
    final todayMoodKey = provider.getMood(DateTime.now());
    final moodInfo = provider.resolveMood(todayMoodKey);
    final moodEmoji = moodInfo?['emoji'] ?? '😊';
    final moodText = moodInfo?['label'] ?? 'Set mood';

    return Center(
      child: Column(
        children: [
          SizedBox(
            width: 250,
            height: 114,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const PersonalInfoScreen()),
                    );
                  },
                  child: AvatarPresets.buildAvatar(
                    user.avatarId,
                    radius: 46,
                    showShadow: true,
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 140,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => MoodPicker.showSheet(context, date: DateTime.now()),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(
                            color: AppTheme.primaryColor.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(moodEmoji, style: const TextStyle(fontSize: 14)),
                            if (moodText.isNotEmpty) ...[
                              const SizedBox(width: 4),
                              Text(
                                moodText,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF14181B),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 10, top: 2),
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 5, top: 2),
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PersonalInfoScreen()),
              );
            },
            child: Text(
              user.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF14181B),
              ),
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => LevelRoadmapModal.show(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.stars_rounded, color: AppTheme.primaryColor, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    "Level ${user.level} • ${provider.userRank}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(HabitProvider provider) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard("${provider.currentGlobalStreak}", "Day Streak", "Best: ${provider.currentGlobalStreak} days", const Color(0xFF6F61EF)),
        _buildStatCard("${provider.totalCompletedCount}", "Habits Completed", "All Time", const Color(0xFF39D2C0)),
        _buildStatCard("${(provider.completionRateThisWeek * 100).toInt()}%", "Completion Rate", "This Week", const Color(0xFF0091FF)),
        _buildStatCard(
          provider.userRank,
          "${provider.user?.xpInCurrentLevel ?? 0}/${provider.user?.xpForNextLevel ?? 100} XP",
          "Level ${provider.user?.level ?? 1}",
          const Color(0xFFFFB800),
        ),
      ],
    );
  }

  Widget _buildStatCard(String value, String label, String sub, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.premiumCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value, 
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label, 
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          Text(
            sub, 
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: AppTheme.subtitleColor),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F7FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events, size: 48, color: Colors.amber),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("You're on a roll! 🥳", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text("Keep your streak alive and unlock more achievements.", style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AchievementsScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppTheme.primaryColor,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text("View"),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsList(BuildContext context) {
    return Column(
      children: [
        _buildSettingItem(
          Icons.person_outline, 
          "Personal Information",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const PersonalInfoScreen()),
            );
          },
        ),
        _buildSettingItem(
          Icons.notifications_none, 
          "Reminder Settings",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ReminderSettingsScreen()),
            );
          },
        ),
        _buildSettingItem(
          Icons.shield_outlined, 
          "Privacy Policy",
          onTap: () async {
            final Uri url = Uri.parse('https://docs.google.com/document/d/1NLgXWZMU47E91FPXps7WiThQdkIE9opBwLmTHH6mI-8');
            final launched = await launchUrl(url, mode: LaunchMode.externalApplication);
            if (!launched && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Could not open browser")),
              );
            }
          },
        ),
        _buildSettingItem(
          Icons.share_outlined, 
          "Share App",
          onTap: () {
            SharePlus.instance.share(
              ShareParams(
                text: 'Check out Habit Diary! Download now and start your streak🚀\nDownload Link: https://play.google.com/store/apps/details?id=com.lumen.habittracker.app',
                subject: 'Habit Diary - Daily Habit Tracker',
              ),
            );
          },
        ),
        _buildSettingItem(
          Icons.help_outline, 
          "Help & Support",
          onTap: () async {
            final Uri emailLaunchUri = Uri(
              scheme: 'mailto',
              path: 'contact.appsinfo@gmail.com',
              query: 'subject=${Uri.encodeComponent("Habit Diary - Daily Habit Tracker")}',
            );
            final launched = await launchUrl(
              emailLaunchUri,
              mode: LaunchMode.externalApplication,
            );
            if (!launched && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("No email app found")),
              );
            }
          },
        ),
        _buildSettingItem(
          Icons.info_outline, 
          "App Info", 
          trailing: "v1.0.0", 
          showChevron: false
        ),
      ],
    );
  }

  Widget _buildSettingItem(IconData icon, String title, {String? trailing, bool showChevron = true, VoidCallback? onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Row(
            children: [
              Icon(icon, size: 24, color: AppTheme.primaryColor),
              const SizedBox(width: 20),
              Expanded(
                child: Text(
                  title, 
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF14181B)),
                ),
              ),
              if (trailing != null) ...[
                Text(trailing, style: TextStyle(color: AppTheme.subtitleColor, fontSize: 14)),
                const SizedBox(width: 10),
              ],
              if (showChevron)
                const Icon(Icons.chevron_right, size: 22, color: Color(0xFF57636C)),
            ],
          ),
        ),
      ),
    );
  }
}
