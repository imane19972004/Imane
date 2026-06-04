import 'package:uuid/uuid.dart';

enum MessageRole { user, assistant }

enum EmotionType {
  calm,
  anxious,
  sad,
  grateful,
  hopeful,
  lost,
  angry,
  lonely,
  neutral,
}

class SakeenaMessage {
  final String id;
  final String conversationId;
  final MessageRole role;
  final String content;
  final String? originalLanguage;
  final EmotionType? detectedEmotion;
  final VerseResponse? verse;
  final DateTime createdAt;
  final bool isVoice;
  final Map<String, String>? translations; // lang → texte

  SakeenaMessage({
    String? id,
    required this.conversationId,
    required this.role,
    required this.content,
    this.originalLanguage,
    this.detectedEmotion,
    this.verse,
    DateTime? createdAt,
    this.isVoice = false,
    this.translations,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  SakeenaMessage copyWith({
    String? content,
    EmotionType? detectedEmotion,
    VerseResponse? verse,
    Map<String, String>? translations,
  }) {
    return SakeenaMessage(
      id: id,
      conversationId: conversationId,
      role: role,
      content: content ?? this.content,
      originalLanguage: originalLanguage,
      detectedEmotion: detectedEmotion ?? this.detectedEmotion,
      verse: verse ?? this.verse,
      createdAt: createdAt,
      isVoice: isVoice,
      translations: translations ?? this.translations,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'conversation_id': conversationId,
        'role': role.name,
        'content': content,
        'original_language': originalLanguage,
        'detected_emotion': detectedEmotion?.name,
        'verse': verse?.toJson(),
        'created_at': createdAt.toIso8601String(),
        'is_voice': isVoice,
      };

  factory SakeenaMessage.fromJson(Map<String, dynamic> json) => SakeenaMessage(
        id: json['id'],
        conversationId: json['conversation_id'],
        role: MessageRole.values.firstWhere((r) => r.name == json['role']),
        content: json['content'],
        originalLanguage: json['original_language'],
        detectedEmotion: json['detected_emotion'] != null
            ? EmotionType.values.firstWhere((e) => e.name == json['detected_emotion'])
            : null,
        verse: json['verse'] != null ? VerseResponse.fromJson(json['verse']) : null,
        createdAt: DateTime.parse(json['created_at']),
        isVoice: json['is_voice'] ?? false,
      );
}

class VerseResponse {
  final String surah;
  final int surahNumber;
  final int verseNumber;
  final String arabicText;
  final String translationFr;
  final String translationEn;
  final String? translationAr;
  final String explanation;
  final String spiritualReminder;
  final String dua;
  final String? recitationUrl;

  const VerseResponse({
    required this.surah,
    required this.surahNumber,
    required this.verseNumber,
    required this.arabicText,
    required this.translationFr,
    required this.translationEn,
    this.translationAr,
    required this.explanation,
    required this.spiritualReminder,
    required this.dua,
    this.recitationUrl,
  });

  String get reference => '$surah ($surahNumber:$verseNumber)';

  Map<String, dynamic> toJson() => {
        'surah': surah,
        'surah_number': surahNumber,
        'verse_number': verseNumber,
        'arabic_text': arabicText,
        'translation_fr': translationFr,
        'translation_en': translationEn,
        'translation_ar': translationAr,
        'explanation': explanation,
        'spiritual_reminder': spiritualReminder,
        'dua': dua,
        'recitation_url': recitationUrl,
      };

  factory VerseResponse.fromJson(Map<String, dynamic> json) => VerseResponse(
        surah: json['surah'],
        surahNumber: json['surah_number'],
        verseNumber: json['verse_number'],
        arabicText: json['arabic_text'],
        translationFr: json['translation_fr'],
        translationEn: json['translation_en'],
        translationAr: json['translation_ar'],
        explanation: json['explanation'],
        spiritualReminder: json['spiritual_reminder'],
        dua: json['dua'],
        recitationUrl: json['recitation_url'],
      );
}
