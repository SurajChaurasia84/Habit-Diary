import 'dart:convert';

class UserProfile {
  static const int xpPerLevel = 100;

  final String name;
  final DateTime joinedDate;
  final int level;
  final int xp;
  final int streakFreezes;
  final String? lastFreezeEarnedDate;
  final String avatarId;

  UserProfile({
    required this.name,
    required this.joinedDate,
    this.level = 1,
    this.xp = 0,
    this.streakFreezes = 9,
    this.lastFreezeEarnedDate,
    this.avatarId = 'default',
  });

  static int levelForXp(int totalXp) {
    int lvl = 1;
    int remaining = totalXp < 0 ? 0 : totalXp;
    while (remaining >= lvl * xpPerLevel) {
      remaining -= lvl * xpPerLevel;
      lvl++;
    }
    return lvl;
  }

  int get xpForNextLevel => level * xpPerLevel;

  int get xpInCurrentLevel {
    int lvl = 1;
    int remaining = xp < 0 ? 0 : xp;
    while (remaining >= lvl * xpPerLevel) {
      remaining -= lvl * xpPerLevel;
      lvl++;
    }
    return remaining;
  }

  double get levelProgress => (xpInCurrentLevel / xpForNextLevel).clamp(0.0, 1.0);

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'joinedDate': joinedDate.toIso8601String(),
      'level': level,
      'xp': xp,
      'streakFreezes': streakFreezes,
      'lastFreezeEarnedDate': lastFreezeEarnedDate,
      'avatarId': avatarId,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    final xp = map['xp'] ?? 0;
    return UserProfile(
      name: map['name'],
      joinedDate: DateTime.parse(map['joinedDate']),
      level: UserProfile.levelForXp(xp),
      xp: xp,
      streakFreezes: map['streakFreezes'] ?? 9,
      lastFreezeEarnedDate: map['lastFreezeEarnedDate'],
      avatarId: map['avatarId'] ?? 'default',
    );
  }

  UserProfile copyWith({
    String? name,
    DateTime? joinedDate,
    int? level,
    int? xp,
    int? streakFreezes,
    String? lastFreezeEarnedDate,
    String? avatarId,
  }) {
    return UserProfile(
      name: name ?? this.name,
      joinedDate: joinedDate ?? this.joinedDate,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      streakFreezes: streakFreezes ?? this.streakFreezes,
      lastFreezeEarnedDate: lastFreezeEarnedDate ?? this.lastFreezeEarnedDate,
      avatarId: avatarId ?? this.avatarId,
    );
  }

  String toJson() => json.encode(toMap());

  factory UserProfile.fromJson(String source) => UserProfile.fromMap(json.decode(source));
}
