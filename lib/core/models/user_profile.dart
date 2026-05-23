enum PreferredLanguage { fr, ar, en, darija }

enum AppLanguage { fr, ar, en }

enum Gender { male, female, unspecified }

class UserProfile {
  final String id;
  final String? email;
  final String? displayName;
  final String? avatarUrl;
  final PreferredLanguage preferredLanguage;
  final AppLanguage appLanguage;
  final bool notificationsEnabled;
  final bool dailyVerseEnabled;
  final String? dailyVerseTime;
  final bool isPremium;
  final int streak;
  final int totalConversations;
  final DateTime createdAt;
  final DateTime? lastActiveAt;
  final Gender gender;

  const UserProfile({
    required this.id,
    this.email,
    this.displayName,
    this.avatarUrl,
    this.preferredLanguage = PreferredLanguage.fr,
    this.appLanguage = AppLanguage.fr,
    this.notificationsEnabled = true,
    this.dailyVerseEnabled = true,
    this.dailyVerseTime = '08:00',
    this.isPremium = false,
    this.streak = 0,
    this.totalConversations = 0,
    required this.createdAt,
    this.lastActiveAt,
    this.gender = Gender.unspecified,
  });

  String get firstName => displayName?.split(' ').first ?? (gender == Gender.female ? 'Sœur' : 'Frère');

  UserProfile copyWith({
    String? displayName,
    String? avatarUrl,
    PreferredLanguage? preferredLanguage,
    AppLanguage? appLanguage,
    bool? notificationsEnabled,
    bool? dailyVerseEnabled,
    String? dailyVerseTime,
    bool? isPremium,
    int? streak,
    int? totalConversations,
    DateTime? lastActiveAt,
    Gender? gender,
  }) {
    return UserProfile(
      id: id,
      email: email,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      appLanguage: appLanguage ?? this.appLanguage,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      dailyVerseEnabled: dailyVerseEnabled ?? this.dailyVerseEnabled,
      dailyVerseTime: dailyVerseTime ?? this.dailyVerseTime,
      isPremium: isPremium ?? this.isPremium,
      streak: streak ?? this.streak,
      totalConversations: totalConversations ?? this.totalConversations,
      createdAt: createdAt,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      gender: gender ?? this.gender,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'display_name': displayName,
        'avatar_url': avatarUrl,
        'preferred_language': preferredLanguage.name,
        'app_language': appLanguage.name,
        'notifications_enabled': notificationsEnabled,
        'daily_verse_enabled': dailyVerseEnabled,
        'daily_verse_time': dailyVerseTime,
        'is_premium': isPremium,
        'streak': streak,
        'total_conversations': totalConversations,
        'created_at': createdAt.toIso8601String(),
        'last_active_at': lastActiveAt?.toIso8601String(),
        'gender': gender.name,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'],
        email: json['email'],
        displayName: json['display_name'],
        avatarUrl: json['avatar_url'],
        preferredLanguage: PreferredLanguage.values.firstWhere(
          (l) => l.name == json['preferred_language'],
          orElse: () => PreferredLanguage.fr,
        ),
        appLanguage: AppLanguage.values.firstWhere(
          (l) => l.name == json['app_language'],
          orElse: () => AppLanguage.fr,
        ),
        notificationsEnabled: json['notifications_enabled'] ?? true,
        dailyVerseEnabled: json['daily_verse_enabled'] ?? true,
        dailyVerseTime: json['daily_verse_time'] ?? '08:00',
        isPremium: json['is_premium'] ?? false,
        streak: json['streak'] ?? 0,
        totalConversations: json['total_conversations'] ?? 0,
        createdAt: DateTime.parse(json['created_at']),
        lastActiveAt: json['last_active_at'] != null
            ? DateTime.parse(json['last_active_at'])
            : null,
        gender: Gender.values.firstWhere(
          (g) => g.name == json['gender'],
          orElse: () => Gender.unspecified,
        ),
      );
}
