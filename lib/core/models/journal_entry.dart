import 'message.dart';

class JournalEntry {
  final String id;
  final String userId;
  final DateTime date;
  final EmotionType mood;
  final String? reflection;
  final List<String> verseIds;
  final int prayerCount;
  final String? gratitudeNote;
  final int moodScore; // 1-10

  const JournalEntry({
    required this.id,
    required this.userId,
    required this.date,
    required this.mood,
    this.reflection,
    this.verseIds = const [],
    this.prayerCount = 0,
    this.gratitudeNote,
    this.moodScore = 5,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'date': date.toIso8601String(),
        'mood': mood.name,
        'reflection': reflection,
        'verse_ids': verseIds,
        'prayer_count': prayerCount,
        'gratitude_note': gratitudeNote,
        'mood_score': moodScore,
      };

  factory JournalEntry.fromJson(Map<String, dynamic> json) => JournalEntry(
        id: json['id'],
        userId: json['user_id'],
        date: DateTime.parse(json['date']),
        mood: EmotionType.values.firstWhere(
          (e) => e.name == json['mood'],
          orElse: () => EmotionType.neutral,
        ),
        reflection: json['reflection'],
        verseIds: List<String>.from(json['verse_ids'] ?? []),
        prayerCount: json['prayer_count'] ?? 0,
        gratitudeNote: json['gratitude_note'],
        moodScore: json['mood_score'] ?? 5,
      );
}

class FavoriteVerse {
  final String id;
  final String userId;
  final String arabicText;
  final String translationFr;
  final String surah;
  final int surahNumber;
  final int verseNumber;
  final String? note;
  final DateTime savedAt;

  const FavoriteVerse({
    required this.id,
    required this.userId,
    required this.arabicText,
    required this.translationFr,
    required this.surah,
    required this.surahNumber,
    required this.verseNumber,
    this.note,
    required this.savedAt,
  });

  String get reference => '$surah ($surahNumber:$verseNumber)';

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'arabic_text': arabicText,
        'translation_fr': translationFr,
        'surah': surah,
        'surah_number': surahNumber,
        'verse_number': verseNumber,
        'note': note,
        'saved_at': savedAt.toIso8601String(),
      };

  factory FavoriteVerse.fromJson(Map<String, dynamic> json) => FavoriteVerse(
        id: json['id'],
        userId: json['user_id'],
        arabicText: json['arabic_text'],
        translationFr: json['translation_fr'],
        surah: json['surah'],
        surahNumber: json['surah_number'],
        verseNumber: json['verse_number'],
        note: json['note'],
        savedAt: DateTime.parse(json['saved_at']),
      );
}
