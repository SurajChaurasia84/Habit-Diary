import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AvatarPreset {
  final String id;
  final String label;
  final IconData icon;
  final List<Color> gradient;

  const AvatarPreset({
    required this.id,
    required this.label,
    required this.icon,
    required this.gradient,
  });
}

class AvatarPresets {
  static const List<AvatarPreset> presets = [
    AvatarPreset(
      id: 'default',
      label: 'Classic',
      icon: Icons.person_rounded,
      gradient: [AppTheme.primaryColor, Color(0xFF6C5CE7)],
    ),
    AvatarPreset(
      id: 'rocket',
      label: 'Achiever',
      icon: Icons.rocket_launch_rounded,
      gradient: [Color(0xFF4B39EF), Color(0xFF24D1E3)],
    ),
    AvatarPreset(
      id: 'fire',
      label: 'Blaze',
      icon: Icons.local_fire_department_rounded,
      gradient: [Color(0xFFFF8A00), Color(0xFFFF5963)],
    ),
    AvatarPreset(
      id: 'crown',
      label: 'Royalty',
      icon: Icons.workspace_premium_rounded,
      gradient: [Color(0xFFF7971E), Color(0xFFFFD200)],
    ),
    AvatarPreset(
      id: 'bolt',
      label: 'Energy',
      icon: Icons.bolt_rounded,
      gradient: [Color(0xFF00B4DB), Color(0xFF0083B0)],
    ),
    AvatarPreset(
      id: 'zen',
      label: 'Zen',
      icon: Icons.self_improvement_rounded,
      gradient: [Color(0xFF39D2C0), Color(0xFF11998E)],
    ),
    AvatarPreset(
      id: 'fitness',
      label: 'Titan',
      icon: Icons.fitness_center_rounded,
      gradient: [Color(0xFFEB3349), Color(0xFFF45C43)],
    ),
    AvatarPreset(
      id: 'scholar',
      label: 'Scholar',
      icon: Icons.auto_stories_rounded,
      gradient: [Color(0xFF8E2DE2), Color(0xFF4A00E0)],
    ),
    AvatarPreset(
      id: 'star',
      label: 'Nova',
      icon: Icons.auto_awesome_rounded,
      gradient: [Color(0xFFEC008C), Color(0xFFFC6767)],
    ),
    AvatarPreset(
      id: 'eco',
      label: 'Growth',
      icon: Icons.eco_rounded,
      gradient: [Color(0xFF56AB2F), Color(0xFFA8E063)],
    ),
  ];

  static AvatarPreset getById(String? id) {
    return presets.firstWhere(
      (p) => p.id == id,
      orElse: () => presets.first,
    );
  }

  static Widget buildAvatar(
    String? avatarId, {
    double radius = 46,
    bool showShadow = false,
  }) {
    final preset = getById(avatarId);
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: preset.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: preset.gradient.first.withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Icon(
        preset.icon,
        size: radius,
        color: Colors.white,
      ),
    );
  }
}
