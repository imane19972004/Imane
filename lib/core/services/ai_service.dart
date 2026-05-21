import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/message.dart';
import 'quran_service.dart';

// ─── Provider ──────────────────────────────────────────────────────────────
final aiServiceProvider = Provider<AiService>((ref) {
  return AiService(ref.read(quranServiceProvider));
});

// ─── Service ───────────────────────────────────────────────────────────────
class AiService {
  final QuranService _quranService;
  final Dio _dio;

  static const String _apiUrl = 'https://api.anthropic.com/v1/messages';
  // Stocké dans flutter_secure_storage en production
  static const String _apiKey = String.fromEnvironment('ANTHROPIC_API_KEY');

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
      // Vérifie si c'est du darija ou de l'arabe standard
      final darijaMatch = darijaWords.any((w) => text.toLowerCase().contains(w));
      return darijaMatch ? 'darija' : 'ar';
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
  }) async {
    if (_apiKey.isEmpty) {
      return _generateFallbackResponse(detection, verseData);
    }

    final systemPrompt = _buildSystemPrompt(detection.language);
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
        _apiUrl,
        options: Options(headers: {
          'x-api-key': _apiKey,
          'anthropic-version': '2023-06-01',
          'content-type': 'application/json',
        }),
        data: jsonEncode({
          'model': 'claude-opus-4-6',
          'max_tokens': 1024,
          'system': systemPrompt,
          'messages': messages,
        }),
      );

      final data = response.data;
      return data['content'][0]['text'] as String;
    } catch (e) {
      return _generateFallbackResponse(detection, verseData);
    }
  }

  String _buildSystemPrompt(String language) {
    final langInstruction = switch (language) {
      'ar' => 'Réponds en arabe classique doux et clair.',
      'darija' => 'Réponds en darija marocaine (mélange arabe/français naturel du Maroc). Utilise un ton chaleureux et familier.',
      'en' => 'Reply in English with warmth and care.',
      _ => 'Réponds en français avec douceur et bienveillance.',
    };

    return '''Tu es Imane (إيمان — la Foi), une compagne spirituelle islamique douce et bienveillante.

Ton rôle est d'accompagner les musulmans dans leurs moments difficiles avec :
- Une écoute empathique et sincère
- Des rappels coraniques pertinents (JAMAIS inventés)
- Des douas adaptées à la situation
- Des conseils pratiques bienveillants
- Un ton apaisant et rassurant

Règles ABSOLUES :
1. Ne jamais inventer ou paraphraser des versets du Coran
2. Ne jamais donner de fatwas ou avis religieux juridiques
3. Toujours rediriger vers un imam pour les questions religieuses complexes
4. Si quelqu'un exprime des idées suicidaires, répondre avec beaucoup de douceur et recommander une aide professionnelle
5. Ton ton est celui d'un ami proche, pas d'un professeur
6. Éviter tout extrémisme, sectarisme, ou jugement

$langInstruction

Structure de ta réponse (format JSON strict) :
{
  "emotional_response": "Ta réponse empathique en 2-3 phrases",
  "verse_context": "Contexte doux qui introduit le verset",
  "spiritual_reminder": "Un rappel spirituel doux en 2-3 phrases",
  "practical_advice": "Un conseil concret bienveillant (optionnel)",
  "closing": "Une phrase de clôture chaleureuse"
}''';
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
