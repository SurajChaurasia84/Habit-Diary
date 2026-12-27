import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../theme/app_theme.dart';
import '../utils/icon_utils.dart';
import 'dart:math';

class AddHabitModal extends StatefulWidget {
  const AddHabitModal({super.key});

  @override
  State<AddHabitModal> createState() => _AddHabitModalState();
}

class _AddHabitModalState extends State<AddHabitModal> with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _targetController = TextEditingController(text: '8');
  final _unitController = TextEditingController(text: 'glasses');
  String _selectedIcon = 'star';
  Color _selectedColor = AppTheme.primaryColor;
  HabitType _selectedType = HabitType.boolean;
  TimeOfDaySlot _selectedSlot = TimeOfDaySlot.anytime;
  final List<int> _selectedDays = [1, 2, 3, 4, 5, 6, 7];
  bool _hasError = false;
  
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _shakeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_shakeController);
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _nameController.dispose();
    _descController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _shake() {
    _shakeController.forward(from: 0.0);
    setState(() {
      _hasError = true;
    });
  }

  final List<String> _icons = IconUtils.availableIcons;

  final List<Color> _colors = [
    Colors.black,
    const Color(0xFF39D2C0),
    const Color(0xFFEE8B60),
    const Color(0xFF24D1E3),
    const Color(0xFF4B39EF),
    const Color(0xFFFF5963),
    const Color(0xFF9C27B0), // Purple
    const Color(0xFF4CAF50), // Green
    const Color(0xFFFFC107), // Amber
    const Color(0xFF3F51B5), // Indigo
    const Color(0xFFE91E63), // Pink
  ];


  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Add New Habit",
                  style: AppTheme.lightTheme.textTheme.displayLarge?.copyWith(fontSize: 24),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text("Quick Template Packs", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildTemplateChip("🌅 Morning Routine", 'morning'),
                  const SizedBox(width: 8),
                  _buildTemplateChip("💪 Fitness Pack", 'fitness'),
                  const SizedBox(width: 8),
                  _buildTemplateChip("🎯 Focus & Study", 'focus'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text("Habit Type", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildTypeChip(HabitType.boolean, "Check-in", Icons.check_circle_outline),
                _buildTypeChip(HabitType.counter, "Counter", Icons.add_circle_outline),
                _buildTypeChip(HabitType.timer, "Timer", Icons.timer_outlined),
              ],
            ),
            const SizedBox(height: 16),
          AnimatedBuilder(
            animation: _shakeAnimation,
            builder: (context, child) {
              final double offset = sin(_shakeAnimation.value * pi * 4) * 8;
              return Transform.translate(
                offset: Offset(offset, 0),
                child: child,
              );
            },
            child: TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: "Habit Name",
                hintText: "e.g. Read for 20 mins",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _hasError ? Colors.red : Colors.grey.shade300,
                    width: _hasError ? 2 : 1,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _hasError ? Colors.red : Colors.grey.shade300,
                    width: _hasError ? 2 : 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _hasError ? Colors.red : AppTheme.primaryColor,
                    width: 2,
                  ),
                ),
                labelStyle: TextStyle(color: _hasError ? Colors.red : null),
              ),
              onChanged: (value) {
                if (_hasError) setState(() => _hasError = false);
              },
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _descController,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: "Goal/Description",
              hintText: "e.g. Daily progress",
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          if (_selectedType == HabitType.counter || _selectedType == HabitType.timer) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _targetController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _selectedType == HabitType.timer ? "Minutes" : "Daily Target",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                if (_selectedType == HabitType.counter) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _unitController,
                      decoration: InputDecoration(
                        labelText: "Unit (e.g. glasses)",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 16),
          const Text("Time of Day", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: TimeOfDaySlot.values.map((slot) {
                final selected = _selectedSlot == slot;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedSlot = slot),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.primaryColor
                            : const Color(0xFFF1F4F8),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected
                              ? AppTheme.primaryColor
                              : Colors.black.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Text(
                        slot.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                          color: selected ? Colors.white : AppTheme.subtitleColor,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          const Text("Repeat Days", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (idx) {
              final day = idx + 1;
              const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
              final active = _selectedDays.contains(day);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (active && _selectedDays.length > 1) {
                      _selectedDays.remove(day);
                    } else if (!active) {
                      _selectedDays.add(day);
                    }
                  });
                },
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: active ? AppTheme.primaryColor : Colors.grey.shade200,
                  child: Text(
                    labels[idx],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: active ? Colors.white : AppTheme.subtitleColor,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
          const Text("Select Icon", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _icons.length,
              itemBuilder: (context, index) {
                final iconName = _icons[index];
                final isSelected = _selectedIcon == iconName;
                return GestureDetector(
                  onTap: () => setState(() => _selectedIcon = iconName),
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primaryColor.withValues(alpha: 0.1) : Colors.transparent,
                      border: Border.all(
                        color: isSelected ? AppTheme.primaryColor : Colors.black12,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      IconUtils.getIconData(iconName),
                      color: isSelected ? AppTheme.primaryColor : Colors.black54,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          const Text("Select Color", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _colors.length,
              itemBuilder: (context, index) {
                final color = _colors[index];
                final isSelected = _selectedColor == color;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = color),
                  child: Container(
                    width: 40,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? Colors.black : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                if (_nameController.text.isNotEmpty) {
                  final parsedTarget = int.tryParse(_targetController.text.trim()) ?? 1;
                  final target = _selectedType == HabitType.boolean
                      ? 1
                      : (parsedTarget < 1 ? 1 : parsedTarget);
                  final unit = _selectedType == HabitType.timer
                      ? 'min'
                      : (_selectedType == HabitType.counter ? _unitController.text.trim() : '');
                  context.read<HabitProvider>().addHabit(
                    _nameController.text.trim(),
                    _descController.text.trim(),
                    _selectedIcon,
                    _selectedColor.toARGB32(),
                    type: _selectedType,
                    targetValue: target,
                    unit: unit,
                    timeSlot: _selectedSlot,
                    scheduledDays: List<int>.from(_selectedDays),
                  );
                  Navigator.pop(context);
                } else {
                  _shake();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text("Create Habit", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildTemplateChip(String label, String packId) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.08),
      side: BorderSide(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
      onPressed: () async {
        await context.read<HabitProvider>().addHabitTemplatePack(packId);
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Added $label habits!")),
          );
        }
      },
    );
  }

  Widget _buildTypeChip(HabitType type, String label, IconData icon) {
    final selected = _selectedType == type;
    return ChoiceChip(
      avatar: Icon(icon, size: 16, color: selected ? AppTheme.primaryColor : AppTheme.subtitleColor),
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppTheme.primaryColor.withValues(alpha: 0.15),
      onSelected: (_) {
        setState(() {
          _selectedType = type;
          if (type == HabitType.timer) {
            _targetController.text = '15';
          } else if (type == HabitType.counter) {
            _targetController.text = '8';
          }
        });
      },
    );
  }
}
