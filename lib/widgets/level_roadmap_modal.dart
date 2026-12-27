import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_profile.dart';
import '../providers/habit_provider.dart';
import '../theme/app_theme.dart';

class LevelRoadmapModal extends StatelessWidget {
  const LevelRoadmapModal({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const LevelRoadmapModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final currentLevel = provider.userLevel;
    final ranks = HabitProvider.levelRanks;
    final isGrandmaster = currentLevel > ranks.length;
    final totalItems = ranks.length + 1 + (isGrandmaster ? 1 : 0); // Levels 1..10 + Level 10+ (+ congrats)

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        minChildSize: 0.45,
        maxChildSize: 0.9,
        builder: (ctx, scrollController) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Level Roadmap",
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Level $currentLevel • ${provider.userRank}",
                          style: TextStyle(fontSize: 13, color: AppTheme.subtitleColor),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: totalItems,
                    itemBuilder: (context, index) {
                      if (index == ranks.length + 1) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 6, bottom: 16),
                          child: Center(
                            child: Text(
                              "Congratulations! You're a Grandmaster.\nKeep pushing your limits!🚀",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ),
                        );
                      }

                      final isMaxTier = index == ranks.length;
                      final levelNum = index + 1;
                      final isReached = isMaxTier
                          ? currentLevel > ranks.length
                          : currentLevel >= levelNum;
                      final isCurrent = isMaxTier
                          ? currentLevel > ranks.length
                          : currentLevel == levelNum;
                      final nextReached = isMaxTier
                          ? false
                          : (index + 1 == ranks.length
                              ? currentLevel > ranks.length
                              : currentLevel >= levelNum + 1);

                      final circleText = isMaxTier ? "10+" : "$levelNum";
                      final levelTitle = isMaxTier ? "Level 10+" : "Level $levelNum";
                      final rankName = isMaxTier
                          ? HabitProvider.maxLevelRank
                          : ranks[index];
                      final xpNeeded = levelNum * UserProfile.xpPerLevel;
                      final xpLabel = isCurrent
                          ? "${provider.user?.xpInCurrentLevel ?? 0} / ${provider.user?.xpForNextLevel ?? xpNeeded} XP"
                          : (isMaxTier ? "$xpNeeded+ XP" : "$xpNeeded XP");

                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: 44,
                              child: Column(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isCurrent
                                          ? AppTheme.primaryColor
                                          : (isReached
                                              ? AppTheme.primaryColor.withValues(alpha: 0.14)
                                              : const Color(0xFFF1F4F8)),
                                      shape: BoxShape.circle,
                                      border: isCurrent
                                          ? Border.all(
                                              color: AppTheme.primaryColor.withValues(alpha: 0.35),
                                              width: 3,
                                            )
                                          : null,
                                    ),
                                    child: isCurrent
                                        ? Text(
                                            circleText,
                                            style: TextStyle(
                                              fontSize: isMaxTier ? 12 : 14,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          )
                                        : (isReached
                                            ? const Icon(
                                                Icons.check_rounded,
                                                size: 20,
                                                color: AppTheme.primaryColor,
                                              )
                                            : Icon(
                                                Icons.lock_outline_rounded,
                                                size: 18,
                                                color: AppTheme.subtitleColor,
                                              )),
                                  ),
                                  if (!isMaxTier)
                                    Expanded(
                                      child: Container(
                                        width: 3,
                                        margin: const EdgeInsets.symmetric(vertical: 2),
                                        decoration: BoxDecoration(
                                          color: nextReached
                                              ? AppTheme.primaryColor.withValues(alpha: 0.3)
                                              : Colors.grey.shade200,
                                          borderRadius: BorderRadius.circular(2),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 16, top: 6),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                levelTitle,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold,
                                                  decoration: (isReached && !isCurrent)
                                                      ? TextDecoration.lineThrough
                                                      : null,
                                                  decorationColor: AppTheme.subtitleColor.withValues(alpha: 0.6),
                                                  color: isCurrent
                                                      ? const Color(0xFF14181B)
                                                      : (isReached
                                                          ? AppTheme.subtitleColor.withValues(alpha: 0.55)
                                                          : AppTheme.subtitleColor),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                "•  $rankName",
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  decoration: (isReached && !isCurrent)
                                                      ? TextDecoration.lineThrough
                                                      : null,
                                                  decorationColor: AppTheme.subtitleColor.withValues(alpha: 0.6),
                                                  color: isCurrent
                                                      ? AppTheme.primaryColor
                                                      : (isReached
                                                          ? AppTheme.subtitleColor.withValues(alpha: 0.55)
                                                          : AppTheme.subtitleColor),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            xpLabel,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppTheme.subtitleColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isCurrent)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryColor.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Text(
                                          "Current",
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.primaryColor,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
