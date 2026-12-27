import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/habit_provider.dart';
import '../theme/app_theme.dart';

class MoodPicker extends StatelessWidget {
  final DateTime date;
  final VoidCallback? onMoodSelected;

  const MoodPicker({
    super.key,
    required this.date,
    this.onMoodSelected,
  });

  static Future<void> showSheet(BuildContext context, {required DateTime date}) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "How are you feeling?",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                MoodPicker(
                  date: date,
                  onMoodSelected: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAddCustomMoodDialog(BuildContext context, HabitProvider provider) async {
    final emojiController = TextEditingController(text: '✨');
    final labelController = TextEditingController();
    const quickEmojis = ['✨', '💪', '🎯', '🧘', '🥳', '😎', '☕', '🌧️'];

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text("Add Custom Mood"),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: SizedBox(
            width: 300,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: quickEmojis.map((e) {
                      final active = emojiController.text == e;
                      return GestureDetector(
                        onTap: () => setDialogState(() => emojiController.text = e),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: active
                                ? AppTheme.primaryColor.withValues(alpha: 0.15)
                                : const Color(0xFFF1F4F8),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: active ? AppTheme.primaryColor : Colors.transparent,
                            ),
                          ),
                          child: Text(e, style: const TextStyle(fontSize: 20)),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emojiController,
                    decoration: InputDecoration(
                      labelText: "Emoji",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: labelController,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: "Mood text (optional)",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                if (emojiController.text.trim().isNotEmpty) {
                  Navigator.pop(ctx, true);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text("Add"),
            ),
          ],
        ),
      ),
    );

    if (created == true) {
      final newKey = await provider.addCustomMood(
        emojiController.text.trim(),
        labelController.text.trim(),
      );
      await provider.setMood(date, newKey);
      onMoodSelected?.call();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      emojiController.dispose();
      labelController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HabitProvider>(
      builder: (context, provider, _) {
        final selectedKey = provider.getMood(date);
        final moods = provider.allMoods;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                ...moods.map((m) {
                  final key = m['key']!;
                  final isCustom = key.startsWith('custom_');
                  final selected = selectedKey == key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        GestureDetector(
                          onTap: () {
                            provider.setMood(date, key);
                            onMoodSelected?.call();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.primaryColor.withValues(alpha: 0.14)
                                  : const Color(0xFFF1F4F8),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected ? AppTheme.primaryColor : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(m['emoji']!, style: const TextStyle(fontSize: 20)),
                                if ((m['label'] ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    m['label']!,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                                      color: selected ? AppTheme.primaryColor : AppTheme.subtitleColor,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (isCustom)
                          Positioned(
                            top: -6,
                            right: -6,
                            child: GestureDetector(
                              onTap: () => provider.deleteCustomMood(key),
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: Colors.redAccent,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 1.5),
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 11,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
                GestureDetector(
                  onTap: () => _showAddCustomMoodDialog(context, provider),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.primaryColor.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 22, color: AppTheme.primaryColor),
                        SizedBox(height: 3),
                        Text(
                          "Custom",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
