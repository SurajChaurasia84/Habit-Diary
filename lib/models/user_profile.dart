import 'dart:convert';

class UserProfile {
  static const int xpPerLevel = 100;

  final String name;
  final DateTime joinedDate;
  final int level;
  final int xp;
  final int streakFreezes;
  final String avatarId;

  UserProfile({
    required this.name,
    required this.joinedDate,
    this.level = 1,
    this.xp = 0,
    this.streakFreezes = 1,
    this.avatarId = 'default',
  });

  int get xpInCurrentLevel => xp % xpPerLevel;
  double get levelProgress => (xpInCurrentLevel / xpPerLevel).clamp(0.0, 1.0);

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'joinedDate': joinedDate.toIso8601String(),
      'level': level,
      'xp': xp,
      'streakFreezes': streakFreezes,
      'avatarId': avatarId,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    final xp = map['xp'] ?? 0;
    return UserProfile(
      name: map['name'],
      joinedDate: DateTime.parse(map['joinedDate']),
      level: map['level'] ?? (xp ~/ xpPerLevel) + 1,
      xp: xp,
      streakFreezes: map['streakFreezes'] ?? 1,
      avatarId: map['avatarId'] ?? 'default',
    );
  }

  UserProfile copyWith({
    String? name,
    DateTime? joinedDate,
    int? level,
    int? xp,
    int? streakFreezes,
    String? avatarId,
  }) {
    return UserProfile(
      name: name ?? this.name,
      joinedDate: joinedDate ?? this.joinedDate,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      streakFreezes: streakFreezes ?? this.streakFreezes,
      avatarId: avatarId ?? this.avatarId,
    );
  }

  String toJson() => json.encode(toMap());

  factory UserProfile.fromJson(String source) => UserProfile.fromMap(json.decode(source));
}
