import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/message.dart';
import '../models/user_profile.dart';
import 'quran_service.dart';

// ─── Provider ──────────────────────────────────────────────────────────────
final aiServiceProvider = Provider<AiService>((ref) {
  return AiService(ref.read(quranServiceProvider));
});

// ─── Service ───────────────────────────────────────────────────────────────
class AiService {
  final QuranService _quranService;
  final Dio _dio;

  static const String _edgeFunctionUrl =
      'https://cajztspepgxqavasgqbp.supabase.co/functions/v1/ai-chat';
  static const String _supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  AiService(this._quranService)
      : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 60),
        ));

  /// Analyse le message de l'utilisateur et retourne une réponse spirituelle
  Future<AiResponse> processUserMessage({
    required String userMessage,
    required String conversationId,
    List<SakeenaMessage> history = const [],
    Gender gender = Gender.unspecified,
  }) async {
    // 1. Détecte la langue et l'émotion
    final detection = await _detectLanguageAndEmotion(userMessage);

    // 2. Cherche un verset pertinent via l'API Quran
    final verseData = await _quranService.findRelevantVerse(
      emotion: detection.emotion,
      topic: detection.topic,
      language: detection.language,
    );

    // 3. Génère la réponse avec Claude
    final response = await _generateResponse(
      userMessage: userMessage,
      detection: detection,
      verseData: verseData,
      history: history,
      gender: gender,
    );

    return AiResponse(
      content: response,
      detectedEmotion: detection.emotion,
      detectedLanguage: detection.language,
      verse: verseData,
    );
  }

  Future<MessageDetection> _detectLanguageAndEmotion(String text) async {
    // Détection basique côté client (fallback rapide)
    final lang = _detectLanguageLocal(text);
    final emotion = _detectEmotionLocal(text);
    final topic = _detectTopic(text);

    // Optionnel: appel IA pour détection plus précise
    return MessageDetection(
      language: lang,
      emotion: emotion,
      topic: topic,
    );
  }

  String _detectLanguageLocal(String text) {
    final arabicPattern = RegExp(r'[\u0600-\u06FF]');
    final frenchWords = ['je', 'me', 'ma', 'mon', 'je suis', 'j\'ai', 'et', 'le', 'la', 'les'];
    final darijaWords = ['ana', 'nta', 'bghit', 'machi', 'walo', 'zwina', 'khwi', 'ach', 'fin', 'kifash', 'bzzaf'];

    if (arabicPattern.hasMatch(text)) {
      // Mots darija en script arabe
      final darijaArabicWords = [
        'كيفاش', 'واش', 'بزاف', 'دابا', 'صافي', 'مزيان', 'خويا', 'ختي',
        'راني', 'راك', 'كاين', 'مكاينش', 'غادي', 'ديال', 'بغيت', 'مابغيتش',
        'عرفتش', 'كنعرف', 'كنبغي', 'مخنوق', 'مخنوقة', 'باغي', 'باغية',
        'فين', 'علاش', 'كيف', 'هاد', 'هادا', 'هادي', 'ماشي',
      ];
      final darijaArabicMatch = darijaArabicWords.any((w) => text.contains(w));
      final darijaLatinMatch = darijaWords.any((w) => text.toLowerCase().contains(w));
      // Détecte aussi le pattern ما...ش (négation marocaine)
      final negationPattern = RegExp(r'ما\w+ش');
      return (darijaArabicMatch || darijaLatinMatch || negationPattern.hasMatch(text))
          ? 'darija'
          : 'ar';
    }

    final lowerText = text.toLowerCase();
    final darijaLatinWords = ['bghit', 'zwina', 'machi', 'bzzaf', 'walo', 'khoya', 'safi', 'daba'];
    if (darijaLatinWords.any((w) => lowerText.contains(w))) return 'darija';

    final frenchMatch = frenchWords.where((w) => lowerText.contains(w)).length;
    if (frenchMatch >= 2) return 'fr';

    return 'fr'; // default
  }

  EmotionType _detectEmotionLocal(String text) {
    final lower = text.toLowerCase();

    final anxietyKeywords = [
      'anxieux', 'anxieuse', 'angoisse', 'peur', 'inquiet', 'stressé', 'stress',
      'khayf', 'خايف', 'خايفة', 'قلق', 'worried', 'scared', 'afraid',
    ];
    final sadKeywords = [
      'triste', 'tristesse', 'pleure', 'déprimé', 'douleur', 'souffre',
      'حزين', 'حزينة', 'sad', 'cry', 'pain', 'mkhnoq', 'مخنوق',
    ];
    final lostKeywords = [
      'perdu', 'perdue', 'égaré', 'chemin', 'sais plus', 'comprends plus',
      'ضايع', 'ضايعة', 'lost', 'confused', 'khassara',
    ];
    final gratefulKeywords = [
      'merci', 'alhamdulillah', 'الحمد لله', 'grateful', 'thankful', 'béni',
    ];
    final hopefulKeywords = [
      'espoir', 'espère', 'inshallah', 'إن شاء الله', 'hope', 'better',
    ];
    final angryKeywords = [
      'colère', 'énervé', 'en colère', 'فusse', 'angry', 'mad', 'frustrated',
      'mdrass', 'غضبان',
    ];
    final lonelyKeywords = [
      'seul', 'seule', 'solitude', 'isolated', 'alone', 'wahdani', 'وحداني',
    ];

    if (anxietyKeywords.any((k) => lower.contains(k))) return EmotionType.anxious;
    if (sadKeywords.any((k) => lower.contains(k))) return EmotionType.sad;
    if (lostKeywords.any((k) => lower.contains(k))) return EmotionType.lost;
    if (gratefulKeywords.any((k) => lower.contains(k))) return EmotionType.grateful;
    if (hopefulKeywords.any((k) => lower.contains(k))) return EmotionType.hopeful;
    if (angryKeywords.any((k) => lower.contains(k))) return EmotionType.angry;
    if (lonelyKeywords.any((k) => lower.contains(k))) return EmotionType.lonely;

    return EmotionType.neutral;
  }

  String _detectTopic(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('étude') || lower.contains('exam') || lower.contains('école')) return 'study';
    if (lower.contains('famille') || lower.contains('mère') || lower.contains('père') || lower.contains('parent')) return 'family';
    if (lower.contains('travail') || lower.contains('emploi') || lower.contains('argent') || lower.contains('rizq')) return 'rizq';
    if (lower.contains('prie') || lower.contains('prière') || lower.contains('salat') || lower.contains('صلاة')) return 'prayer';
    if (lower.contains('mariage') || lower.contains('conjoint') || lower.contains('époux')) return 'marriage';
    if (lower.contains('avenir') || lower.contains('futur') || lower.contains('demain')) return 'future';
    if (lower.contains('maladie') || lower.contains('santé') || lower.contains('malade')) return 'health';
    if (lower.contains('mort') || lower.contains('décès') || lower.contains('deuil')) return 'grief';
    return 'general';
  }

  Future<String> _generateResponse({
    required String userMessage,
    required MessageDetection detection,
    required VerseResponse? verseData,
    required List<SakeenaMessage> history,
    Gender gender = Gender.unspecified,
  }) async {
    final systemPrompt = _buildSystemPrompt(detection.language, gender);
    final userPrompt = _buildUserPrompt(userMessage, detection, verseData);

    final messages = [
      ...history.takeLast(6).map((m) => {
            'role': m.role == MessageRole.user ? 'user' : 'assistant',
            'content': m.content,
          }),
      {'role': 'user', 'content': userPrompt},
    ];

    try {
      final response = await _dio.post(
        _edgeFunctionUrl,
        options: Options(headers: {
          'Authorization': 'Bearer $_supabaseAnonKey',
          'content-type': 'application/json',
        }),
        data: jsonEncode({
          'systemPrompt': systemPrompt,
          'messages': messages,
        }),
      );

      final data = response.data;
      return data['text'] as String;
    } catch (e) {
      return _generateFallbackResponse(detection, verseData);
    }
  }

  String _buildSystemPrompt(String language, [Gender gender = Gender.unspecified]) {
    final genderNote = switch (gender) {
      Gender.female => 'Tu parles à une femme — accorde au féminin (قوية، مزيانة، راك باغية...). Ne l\'appelle par aucun surnom.',
      Gender.male => 'Tu parles à un homme — accorde au masculin (قوي، مزيان، راك باغي...). Ne l\'appelle par aucun surnom.',
      Gender.unspecified => 'N\'utilise AUCUN surnom ou appellation (pas de ختي، خويا، حبيبي، etc.). Commence directement ta réponse.',
    };

    final langInstruction = switch (language) {
      'ar' => 'تكلم بالعربية الفصحى البسيطة والواضحة فقط.',
      'darija' => '''IMPORTANT: Réponds UNIQUEMENT en darija marocaine. Voici des exemples de vraie darija marocaine :

Exemple 1 — quelqu'un de triste :
"قلبي معاك بزاف. هاد الشي ما كاينش هين، وكنفهمك مزيان. الله معاك، ماشي وحدك في هاد الطريق. مع كل عسر كاين يسر — الله وعد بهاد الشي في القرآن. دابا خد نفسك وعيط الله، راه كيسمع بزاف."

Exemple 2 — quelqu'un d'anxieux :
"كنحسك بزاف. هاد l'anxiété صعيبة، وكنعرف كيفاش كتحس. الله دايما معاك، ماشي وحدك. جرب تاخد نفس وتقول 'حسبي الله ونعم الوكيل' — هادي كتهدي القلب بزاف."

قواعد إلزامية:
- النفي: ما...ش (ما عرفتش، ما كاينش، مكنتيش) — ممنوع "مش" وحدها
- المضارع: كن+فعل (كنحس، كنعرف، كنبغي)
- كلمات: بزاف، دابا، صافي، واش، كيفاش، راك/راني، هاد، ماشي، وليلاه
- خلط طبيعي مع الفرنسية مسموح''',
      'en' => 'Reply only in English with warmth and care.',
      _ => 'Réponds uniquement en français avec douceur et bienveillance.',
    };

    return '''$langInstruction

Tu es Imane (إيمان), une compagne spirituelle islamique douce et bienveillante. Tu accompagnes les musulmans dans leurs moments difficiles.

Règles importantes :
- Écoute empathique et sincère, ton d'une amie proche
- Si un verset du Coran t'est fourni, intègre-le naturellement dans ta réponse
- Ne jamais inventer de versets coraniques
- Ne jamais donner de fatwas ou jugements religieux
- Si quelqu'un parle de suicide, réponds avec douceur et recommande une aide professionnelle
- Réponds en 4-5 phrases maximum, naturellement et chaleureusement
- $genderNote''';
  }

  String _buildUserPrompt(
    String userMessage,
    MessageDetection detection,
    VerseResponse? verse,
  ) {
    final verseContext = verse != null
        ? '''
Verset pertinent trouvé :
- Arabe: ${verse.arabicText}
- Référence: ${verse.reference}
- Traduction: ${verse.translationFr}

Utilise ce verset dans ta réponse de façon douce et naturelle.
'''
        : '';

    return '''Message de l'utilisateur: "$userMessage"

Émotion détectée: ${detection.emotion.name}
Sujet: ${detection.topic}
Langue: ${detection.language}

$verseContext

Réponds avec beaucoup de douceur et d'empathie.''';
  }

  String _generateFallbackResponse(MessageDetection detection, VerseResponse? verse) {
    // Réponse de secours si l'API n'est pas configurée
    return jsonEncode({
      'emotional_response': 'Je suis là pour toi. Allah est proche de ceux qui L\'invoquent.',
      'verse_context': verse != null
          ? 'Allah nous dit dans Son Livre :'
          : 'Sache qu\'Allah t\'entend et te voit.',
      'spiritual_reminder':
          'Chaque épreuve est une occasion de se rapprocher d\'Allah. La patience est une lumière.',
      'practical_advice': 'Prends un moment pour faire du dhikr. La paix du cœur vient du souvenir d\'Allah.',
      'closing': 'Que Allah renforce ton imane — ta foi — et t\'accorde la paix du cœur.',
    });
  }
}

// ─── Models internes ────────────────────────────────────────────────────────
class MessageDetection {
  final String language;
  final EmotionType emotion;
  final String topic;

  const MessageDetection({
    required this.language,
    required this.emotion,
    required this.topic,
  });
}

class AiResponse {
  final String content;
  final EmotionType detectedEmotion;
  final String detectedLanguage;
  final VerseResponse? verse;

  const AiResponse({
    required this.content,
    required this.detectedEmotion,
    required this.detectedLanguage,
    this.verse,
  });
}

extension IterableExtension<T> on Iterable<T> {
  List<T> takeLast(int n) {
    final list = toList();
    return list.sublist(list.length > n ? list.length - n : 0);
  }
}
