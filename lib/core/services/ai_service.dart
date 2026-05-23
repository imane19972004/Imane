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

    // 2. Cherche un verset pertinent (base de données locale)
    final verseData = _quranService.findRelevantVerse(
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
    final words = lowerText.split(RegExp(r'[\s,\.!?;:]+'));

    final darijaLatinWords = ['bghit', 'zwina', 'machi', 'bzzaf', 'walo', 'khoya', 'safi', 'daba'];
    if (darijaLatinWords.any((w) => lowerText.contains(w))) return 'darija';

    final frenchMatch = frenchWords.where((w) => lowerText.contains(w)).length;
    if (frenchMatch >= 2) return 'fr';

    // English detection — check for unambiguous English words
    final englishWords = ['i', 'the', 'is', 'am', 'are', 'you', 'my', 'we', 'feel',
                          'help', 'sad', 'happy', 'afraid', 'lost', 'need', 'want', 'have'];
    final englishMatch = englishWords.where((w) => words.contains(w)).length;
    if (englishMatch >= 2) return 'en';

    return 'fr'; // default
  }

  EmotionType _detectEmotionLocal(String text) {
    final lower = text.toLowerCase();

    final anxietyKeywords = [
      'anxieux', 'anxieuse', 'angoisse', 'peur', 'inquiet', 'inquiète',
      'stressé', 'stressée', 'stress', 'paniq', 'terrifié', 'terreur',
      'khayf', 'khaifa', 'خايف', 'خايفة', 'قلق', 'قلقان', 'قلقانة',
      'worried', 'scared', 'afraid', 'nervous', 'anxiety',
      'khawf', 'galaq', 'mkhawwaf', 'mkhawwfa',
    ];
    final sadKeywords = [
      'triste', 'tristesse', 'pleure', 'pleuré', 'larmes', 'déprimé', 'déprimée',
      'dépression', 'douleur', 'souffre', 'souffrance', 'mal', 'malheureux',
      'malheureuse', 'dévasté', 'brisé', 'blessé', 'cœur brisé',
      'حزين', 'حزينة', 'مكسور', 'مكسورة', 'مخنوق', 'مخنوقة', 'قلبي',
      'sad', 'cry', 'crying', 'pain', 'hurt', 'broken', 'heartbroken',
      'mkhnoq', 'mkhnoqa', 'hzen', 'hzina', 'bgha ybki', 'kanbki',
    ];
    final lostKeywords = [
      'perdu', 'perdue', 'égaré', 'égarée', 'chemin', 'sais plus', 'comprends plus',
      'confus', 'confuse', 'déboussolé', 'direction', 'sens de la vie',
      'ضايع', 'ضايعة', 'تايه', 'تايها',
      'lost', 'confused', 'don\'t know', 'no direction',
      'dayea', 'tayeh', 'ma3rafsh', 'ma3raftsh',
    ];
    final gratefulKeywords = [
      'merci', 'reconnaissant', 'reconnaissante', 'béni', 'bénie',
      'chance', 'chanceux', 'chanceuse', 'bien', 'heureux', 'heureuse',
      'joie', 'content', 'contente', 'bonheur', 'alhamdulillah', 'hamdulillah',
      'الحمد لله', 'الحمدلله', 'شاكر', 'شاكرة', 'نعمة',
      'grateful', 'thankful', 'blessed', 'happy', 'joy',
      'mzyan', 'mezyan', 'zwina', 'zwine', '7amdullah',
    ];
    final hopefulKeywords = [
      'espoir', 'espère', 'espérer', 'confiance', 'futur', 'demain',
      'améliorer', 'mieux', 'aller mieux', 'positif', 'positive',
      'inshallah', 'inch\'allah', 'إن شاء الله', 'إنشاء الله', 'ربما',
      'hope', 'hopeful', 'better', 'improve', 'will be fine',
      'nchallah', 'inchallah', 'ykon mzyan',
    ];
    final angryKeywords = [
      'colère', 'énervé', 'énervée', 'en colère', 'furieux', 'furieuse',
      'rage', 'agacé', 'agacée', 'frustré', 'frustrée', 'injustice',
      'غضبان', 'غضبانة', 'معصب', 'معصبة', 'زعفان', 'زعفانة',
      'angry', 'mad', 'furious', 'frustrated', 'irritated',
      'mdrass', '3asban', '3asbana', 'za3fan',
    ];
    final lonelyKeywords = [
      'seul', 'seule', 'solitude', 'isolé', 'isolée', 'abandon', 'abandonné',
      'personne', 'incompris', 'incomprise', 'pas compris',
      'وحداني', 'وحدي', 'مفيش حد', 'ما عندي حتى حد',
      'lonely', 'alone', 'isolated', 'nobody',
      'wa7dani', 'wa7dania', 'bwa7di', 'ma3andich',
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
    if (lower.contains('étude') || lower.contains('exam') || lower.contains('école') ||
        lower.contains('bac') || lower.contains('université') || lower.contains('cours') ||
        lower.contains('dars') || lower.contains('imtihan') || lower.contains('مدرسة') ||
        lower.contains('امتحان') || lower.contains('دراسة')) return 'study';
    if (lower.contains('famille') || lower.contains('mère') || lower.contains('père') ||
        lower.contains('parent') || lower.contains('frère') || lower.contains('sœur') ||
        lower.contains('mama') || lower.contains('baba') || lower.contains('والدين') ||
        lower.contains('عيلة') || lower.contains('أم') || lower.contains('أب')) return 'family';
    if (lower.contains('travail') || lower.contains('emploi') || lower.contains('argent') ||
        lower.contains('rizq') || lower.contains('salaire') || lower.contains('chômage') ||
        lower.contains('job') || lower.contains('رزق') || lower.contains('فلوس') ||
        lower.contains('خدمة') || lower.contains('شغل')) return 'rizq';
    if (lower.contains('prière') || lower.contains('prier') || lower.contains('salat') ||
        lower.contains('صلاة') || lower.contains('allah') || lower.contains('الله') ||
        lower.contains('dieu') || lower.contains('foi') || lower.contains('islam') ||
        lower.contains('salat') || lower.contains('صلي') || lower.contains('ربي')) return 'prayer';
    if (lower.contains('mariage') || lower.contains('mari') || lower.contains('femme') ||
        lower.contains('conjoint') || lower.contains('époux') || lower.contains('zawaj') ||
        lower.contains('زواج') || lower.contains('راجل') || lower.contains('مرا')) return 'marriage';
    if (lower.contains('maladie') || lower.contains('santé') || lower.contains('malade') ||
        lower.contains('médecin') || lower.contains('hopital') || lower.contains('douleur') ||
        lower.contains('مريض') || lower.contains('مرض') || lower.contains('الصحة')) return 'health';
    if (lower.contains('mort') || lower.contains('décès') || lower.contains('deuil') ||
        lower.contains('perdu quelqu') || lower.contains('mourir') ||
        lower.contains('وفاة') || lower.contains('مات') || lower.contains('مصيبة')) return 'grief';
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
      'darija' => '''أجب بالدارجة المغربية فقط (الدارجة المكتوبة بالحروف العربية).

قواعد الدارجة المغربية:
- النفي: ما...ش (ما عرفتش، ما كاينش، مكنتيش)
- المضارع: كن+فعل (كنحس، كنعرف، كنبغي)
- كلمات أساسية: بزاف، دابا، صافي، واش، كيفاش، راك/راني، هاد، ماشي، مزيان، والله، إن شاء الله
- خلط طبيعي مع الفرنسية مسموح (مثل: هاد la situation صعيبة)
- 4-5 جمل فقط، بأسلوب صديقة حقيقية قريبة من القلب''',
      'en' => 'IMPORTANT: You MUST reply in English only. Do not use French at all. Reply with warmth and care, like a close friend.',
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

    final closing = switch (detection.language) {
      'en' => 'Reply in English only, with gentleness and empathy.',
      'ar' => 'أجب بالعربية فقط، بلطف وتعاطف.',
      'darija' => 'جاوب بالدارجة المغربية فقط، بلطف وتعاطف.',
      _ => 'Réponds en français uniquement, avec beaucoup de douceur et d\'empathie.',
    };

    return '''Message de l'utilisateur: "$userMessage"

Émotion détectée: ${detection.emotion.name}
Sujet: ${detection.topic}
Langue: ${detection.language}

$verseContext

$closing''';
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
