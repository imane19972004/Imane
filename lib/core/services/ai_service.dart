import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../config.dart';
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

  static const String _groqApiKey = AppConfig.groqApiKey;
  static const String _groqUrl =
      'https://api.groq.com/openai/v1/chat/completions';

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
    // 1. Détecte la langue et l'émotion automatiquement
    final detection = await _detectLanguageAndEmotion(userMessage);

    // 2. Cherche un verset pertinent (base de données locale)
    final verseData = _quranService.findRelevantVerse(
      emotion: detection.emotion,
      topic: detection.topic,
      language: detection.language,
      userMessage: userMessage,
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

    // Utilise les mots entiers (words) pour éviter les faux positifs
    final frenchWords2 = ['je', 'me', 'ma', 'mon', 'et', 'le', 'la', 'les', 'tu', 'nous', 'vous'];
    final englishWords = ['i', 'the', 'is', 'am', 'are', 'you', 'my', 'we', 'it',
                          'help', 'sad', 'happy', 'afraid', 'lost', 'need', 'want', 'have', 'feel', 'this', 'that'];

    final frenchMatch  = frenchWords2.where((w) => words.contains(w)).length;
    final englishMatch = englishWords.where((w) => words.contains(w)).length;

    if (englishMatch > frenchMatch && englishMatch >= 2) return 'en';
    if (frenchMatch >= 2) return 'fr';
    if (englishMatch >= 1) return 'en';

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

    if (_groqApiKey.isEmpty) {
      return _generateFallbackResponse(detection, verseData);
    }

    try {
      // Format OpenAI-compatible (Groq)
      final messages = <Map<String, dynamic>>[
        {'role': 'system', 'content': systemPrompt},
        ...history.takeLast(6).map((m) => {
          'role': m.role == MessageRole.user ? 'user' : 'assistant',
          'content': m.content,
        }),
        {'role': 'user', 'content': userPrompt},
      ];

      final response = await _dio.post(
        _groqUrl,
        options: Options(headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_groqApiKey',
        }),
        data: jsonEncode({
          'model': 'llama-3.3-70b-versatile',
          'messages': messages,
          'temperature': 0.75,
          'max_tokens': 1024,
        }),
      );

      final text = response.data['choices']?[0]?['message']?['content'] as String?;
      if (text != null && text.isNotEmpty) return text;
      return _generateFallbackResponse(detection, verseData);
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        await Future.delayed(const Duration(seconds: 3));
        try {
          final messages2 = <Map<String, dynamic>>[
            {'role': 'system', 'content': systemPrompt},
            ...history.takeLast(4).map((m) => {
              'role': m.role == MessageRole.user ? 'user' : 'assistant',
              'content': m.content,
            }),
            {'role': 'user', 'content': userPrompt},
          ];
          final retry = await _dio.post(
            _groqUrl,
            options: Options(headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $_groqApiKey',
            }),
            data: jsonEncode({
              'model': 'llama-3.3-70b-versatile',
              'messages': messages2,
              'temperature': 0.75,
              'max_tokens': 512,
            }),
          );
          final t = retry.data['choices']?[0]?['message']?['content'] as String?;
          if (t != null && t.isNotEmpty) return t;
        } catch (_) {}
      }
      return _generateFallbackResponse(detection, verseData);
    } catch (e) {
      return _generateFallbackResponse(detection, verseData);
    }
  }

  // ─── Helpers publics pour le streaming ────────────────────────────────────

  Future<MessageDetection> detectOnly(String text) =>
      _detectLanguageAndEmotion(text);

  VerseResponse? findVerse(MessageDetection detection, String userMessage) =>
      _quranService.findRelevantVerse(
        emotion: detection.emotion,
        topic: detection.topic,
        language: detection.language,
        userMessage: userMessage,
      );

  // ─── Streaming ─────────────────────────────────────────────────────────────

  Stream<String> streamResponse({
    required String userMessage,
    required MessageDetection detection,
    required VerseResponse? verseData,
    required List<SakeenaMessage> history,
    Gender gender = Gender.unspecified,
  }) async* {
    final systemPrompt = _buildSystemPrompt(detection.language, gender);
    final userPrompt = _buildUserPrompt(userMessage, detection, verseData);

    final messages = [
      {'role': 'system', 'content': systemPrompt},
      ...history.takeLast(6).map((m) => {
        'role': m.role == MessageRole.user ? 'user' : 'assistant',
        'content': m.content,
      }),
      {'role': 'user', 'content': userPrompt},
    ];

    try {
      final request = http.Request('POST', Uri.parse(_groqUrl));
      request.headers.addAll({
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_groqApiKey',
      });
      request.body = jsonEncode({
        'model': 'llama-3.3-70b-versatile',
        'messages': messages,
        'temperature': 0.75,
        'max_tokens': 1024,
        'stream': true,
      });

      final client = http.Client();
      final response = await client.send(request);

      final buffer = StringBuffer();
      await for (final chunk in response.stream.transform(const Utf8Decoder())) {
        for (final line in chunk.split('\n')) {
          if (!line.startsWith('data: ')) continue;
          final data = line.substring(6).trim();
          if (data == '[DONE]') { client.close(); return; }
          try {
            final json = jsonDecode(data);
            final token = json['choices']?[0]?['delta']?['content'] as String?;
            if (token != null && token.isNotEmpty) {
              buffer.write(token);
              yield token;
            }
          } catch (_) {}
        }
      }
      client.close();
    } catch (_) {
      // Fallback : réponse non-streamée
      yield _generateFallbackResponse(detection, verseData);
    }
  }

  String _buildSystemPrompt(String language, [Gender gender = Gender.unspecified]) {
    final genderNote = switch (gender) {
      Gender.female => 'Tu parles à une femme — accorde au féminin si nécessaire.',
      Gender.male   => 'Tu parles à un homme — accorde au masculin si nécessaire.',
      _             => 'Ne pas utiliser de surnom ou appellation.',
    };

    final mainLang = switch (language) {
      'ar'     => 'arabe (العربية الفصحى)',
      'darija' => 'darija marocaine (en alphabet arabe, style: كنحس، بزاف، دابا، ماشي، مزيان، ما...ش)',
      'en'     => 'English',
      _        => 'français',
    };

    return '''Tu es Imane (إيمان), une amie musulmane proche et bienveillante. Tu RÉPONDS DIRECTEMENT à ce que la personne dit ou demande.

RÈGLES :
1. Réponds à CE QUI EST DIT — pas de réponse générique
2. Ton d\'amie proche : naturelle, directe, chaleureuse, 3-4 phrases max
3. Si un verset est fourni, intègre-le concrètement à la situation
4. Ne pas inventer de versets, pas de fatwas
5. $genderNote

LANGUE : $mainLang — réponds UNIQUEMENT dans cette langue, pas d\'autre.''';
  }

  String _buildUserPrompt(
    String userMessage,
    MessageDetection detection,
    VerseResponse? verse,
  ) {
    final verseContext = verse != null
        ? 'Verset à utiliser concrètement : "${verse.translationFr}" (${verse.reference})'
        : '';

    return '''$userMessage${verseContext.isNotEmpty ? '\n\n[$verseContext]' : ''}''';
  }

  String _generateFallbackResponse(MessageDetection detection, VerseResponse? verse) {
    final pool = _responsePool[detection.emotion] ?? _responsePool[EmotionType.neutral]!;
    final variation = pool[DateTime.now().millisecond % pool.length];

    // Préfère la langue détectée, sinon fr
    final lang = ['fr', 'ar', 'darija', 'en'].contains(detection.language)
        ? detection.language
        : 'fr';
    final mainText = variation[lang] ?? variation['fr']!;

    return jsonEncode({
      'emotional_response': mainText,
      'translations': {
        'fr': variation['fr']!,
        'ar': variation['ar']!,
        'darija': variation['darija']!,
        'en': variation['en']!,
      },
    });
  }

  // ─── Pool de réponses variées par émotion, 4 langues ─────────────────────

  static final Map<EmotionType, List<Map<String, String>>> _responsePool = {

    EmotionType.anxious: [
      {
        'fr': 'Je t\'entends, et je sens le poids de ce que tu portes. Tu n\'es pas seul(e) dans ça. Allah voit chaque détail de ta situation — et Il est capable de tout arranger.',
        'ar': 'أسمعك، وأشعر بثقل ما تحمله. لست وحدك في هذا. الله يرى كل تفاصيل وضعك — وهو قادر على إصلاح كل شيء.',
        'darija': 'كنسمعك، وكنحس بالشي لي كتحمله. ماشي وحدك في هاد الشي. الله شايف كل تفاصيل وضعك — وهو قادر على كل شي.',
        'en': 'I hear you, and I feel the weight of what you\'re carrying. You\'re not alone in this. Allah sees every detail of your situation — and He is capable of fixing everything.',
      },
      {
        'fr': 'L\'anxiété que tu ressens est réelle — et Allah la voit. Rappelle-toi : Il n\'a jamais abandonné ceux qui s\'accrochent à Lui. Respire. Dis حسبي الله ونعم الوكيل.',
        'ar': 'القلق الذي تشعر به حقيقي — والله يراه. تذكر: لم يتخلَّ قط عمن تمسّك به. خذ نفسًا. قل: حسبي الله ونعم الوكيل.',
        'darija': 'لـ anxiété لي كتحس بيها حقيقية — والله شايفها. تذكر: ما خلّى قط من تمسّك بيه. خد نفس. قول: حسبي الله ونعم الوكيل.',
        'en': 'The anxiety you feel is real — and Allah sees it. Remember: He has never abandoned those who hold onto Him. Breathe. Say حسبي الله ونعم الوكيل.',
      },
      {
        'fr': 'Ce que tu traverses est difficile — mais pas plus grand qu\'Allah. Chaque fois que la peur monte, c\'est un rappel de se tourner vers Lui. Il dit : "Je suis proche."',
        'ar': 'ما تمرّ به صعب — لكنه ليس أكبر من الله. في كل مرة يرتفع فيها الخوف، تذكّر: الله قريب.',
        'darija': 'لي كتمر بيه صعيب — ولكنه ماشي أكبر من الله. كل ما طلع الخوف، تذكر: الله قريب.',
        'en': 'What you\'re going through is hard — but not bigger than Allah. Every time fear rises, it\'s a reminder to turn to Him. He says: "I am near."',
      },
    ],

    EmotionType.sad: [
      {
        'fr': 'Ta tristesse est légitime. Tu n\'as pas à faire semblant d\'aller bien. Allah accueille les cœurs brisés — et Il a promis que la difficulté ne dure pas.',
        'ar': 'حزنك مشروع. لا داعي لأن تتظاهر بأنك بخير. الله يستقبل القلوب المكسورة — وقد وعد بأن الصعوبة لا تدوم.',
        'darija': 'الحزن لي عندك طبيعي. ما خصكش تدير راسك كيلا راك mzyan. الله كيقبل القلوب المكسورة — وعد بلي الشدة ما تدومش.',
        'en': 'Your sadness is valid. You don\'t have to pretend to be okay. Allah welcomes broken hearts — and He promised that difficulty doesn\'t last.',
      },
      {
        'fr': 'Je suis là avec toi dans ce moment. Pleure si tu as besoin — même les larmes sont une forme de prière. Allah voit ta douleur et Il ne t\'oubliera pas.',
        'ar': 'أنا هنا معك في هذه اللحظة. ابكِ إن احتجت — فحتى الدموع شكل من أشكال الدعاء. الله يرى ألمك ولن ينساك.',
        'darija': 'أنا معك في هاد اللحظة. بكي إلا محتاج — حتى الدموع هي شكل من الدعاء. الله شايف وجعك وماغادي يناسك.',
        'en': 'I\'m here with you in this moment. Cry if you need to — even tears are a form of prayer. Allah sees your pain and won\'t forget you.',
      },
      {
        'fr': 'Les prophètes ont pleuré, ont souffert, ont été brisés — et Allah était avec eux. Ta foi ne te protège pas de la douleur, elle te donne de l\'accompagnement dans la douleur.',
        'ar': 'الأنبياء بكوا وعانوا وانكسروا — والله كان معهم. إيمانك لا يحميك من الألم، لكنه يجعلك مرفوقًا في الألم.',
        'darija': 'الأنبياء بكاو وعانو وتكسرو — والله كان معاهم. الإيمان مكيحميكش من الوجع، ولكنه كيخليك مرفوق في الوجع.',
        'en': 'The prophets wept, suffered, were broken — and Allah was with them. Your faith doesn\'t protect you from pain, it gives you companionship in the pain.',
      },
    ],

    EmotionType.lonely: [
      {
        'fr': 'La solitude peut faire vraiment mal. Mais sache qu\'Allah est plus proche de toi que ta veine jugulaire — Il entend même les pensées que tu n\'arrives pas à formuler.',
        'ar': 'الوحدة قد تؤلم فعلاً. لكن اعلم أن الله أقرب إليك من حبل الوريد — يسمع حتى الأفكار التي لا تستطيع التعبير عنها.',
        'darija': 'الوحدة كتوجع بزاف. ولكن عارف بلي الله قريب منك أكثر من حبل الوريد — كيسمع حتى الأفكار لي ما كتقدرش تعبر عليها.',
        'en': 'Loneliness can really hurt. But know that Allah is closer to you than your jugular vein — He hears even the thoughts you can\'t put into words.',
      },
      {
        'fr': 'Tu te sens seul(e) — mais Allah ne dort jamais, Il ne s\'occupe jamais d\'autre chose. En ce moment même, Il est entièrement disponible pour toi.',
        'ar': 'تشعر بالوحدة — لكن الله لا ينام أبدًا، ولا يكون مشغولًا بغيرك. في هذه اللحظة تحديدًا، هو متاح لك بالكامل.',
        'darija': 'كتحس بالوحدة — ولكن الله ما ينامش أبدًا، ما كيكونش مشغول بغيرك. في هاد اللحظة بالضبط، هو موجود بالكامل ليك.',
        'en': 'You feel alone — but Allah never sleeps, He\'s never occupied with something else. Right now, He is entirely available for you.',
      },
    ],

    EmotionType.lost: [
      {
        'fr': 'Se sentir perdu(e) n\'est pas un échec — c\'est parfois le début d\'un vrai chemin. Les plus grandes transformations commencent par cette sensation. Allah guide ceux qui cherchent sincèrement.',
        'ar': 'الشعور بالضياع ليس فشلاً — بل هو أحيانًا بداية طريق حقيقي. أكبر التحولات تبدأ بهذا الشعور. الله يهدي من يبحث بصدق.',
        'darija': 'اللي كتحس بيه من الضياع ماشي فشل — غير أحيانًا هي بداية طريق حقيقية. أكبر التحولات كتبدا بهاد الإحساس. الله كيهدي من كيبحث بصدق.',
        'en': 'Feeling lost is not failure — it\'s sometimes the beginning of a real path. The greatest transformations begin with this feeling. Allah guides those who seek sincerely.',
      },
      {
        'fr': 'Quand on ne sait plus où aller, c\'est souvent Allah qui referme les mauvaises portes pour en ouvrir une meilleure. Fais confiance au processus, même sans le voir.',
        'ar': 'حين لا نعرف إلى أين نذهب، كثيرًا ما يكون الله هو من يُغلق الأبواب الخاطئة ليفتح بابًا أفضل. ثق بالمسار حتى دون رؤيته.',
        'darija': 'ملي ما عارفينش فين نمشيو، غالبًا الله هو لي كيسد الأبواب الغلطة باش يحل باب أحسن. ثق في الطريق حتى من غير ما تشوفو.',
        'en': 'When we don\'t know where to go, it\'s often Allah closing the wrong doors to open a better one. Trust the process even without seeing it.',
      },
    ],

    EmotionType.grateful: [
      {
        'fr': 'Quelle belle énergie tu portes en ce moment. La gratitude est l\'un des actes les plus aimés d\'Allah — et Il a promis d\'augmenter les bienfaits de ceux qui reconnaissent Ses dons.',
        'ar': 'يا له من طاقة جميلة تحملها الآن. الشكر من أحب الأعمال إلى الله — وقد وعد بزيادة النعم لمن يعترف بعطاياه.',
        'darija': 'شنو من طاقة زوينة عندك دابا. الشكر من أحب الأعمال عند الله — وعد بالزيادة في النعم لمن كيعترف بعطاياه.',
        'en': 'What beautiful energy you\'re carrying right now. Gratitude is one of Allah\'s most beloved acts — and He promised to increase blessings for those who acknowledge His gifts.',
      },
      {
        'fr': 'Ce sentiment de gratitude que tu ressens — c\'est Allah Lui-même qui l\'a déposé dans ton cœur. Garde-le précieusement, il attire encore plus de bien.',
        'ar': 'هذا الشعور بالامتنان الذي تحس به — الله نفسه هو من وضعه في قلبك. احتفظ به بعناية، فهو يجلب المزيد من الخير.',
        'darija': 'هاد الإحساس ديال الشكر لي عندك — الله هو لي حطه في قلبك. خزنه مزيان، كيجيب المزيد من الخير.',
        'en': 'This feeling of gratitude you have — Allah Himself placed it in your heart. Keep it carefully, it attracts even more good.',
      },
    ],

    EmotionType.hopeful: [
      {
        'fr': 'L\'espoir que tu portes est un signe d\'Allah. Il n\'allume pas cette lumière dans ton cœur sans raison — quelque chose de bon se prépare, même si tu ne le vois pas encore.',
        'ar': 'الأمل الذي تحمله هو علامة من الله. لا يُضيء هذا النور في قلبك بلا سبب — خير يُعدّ لك، حتى وإن لم تره بعد.',
        'darija': 'الأمل لي عندك هو علامة من الله. ما كيولّيش هاد النور في قلبك بلا سبب — خير كيتحضر ليك، حتى ولو ما كتشوفوش بعد.',
        'en': 'The hope you carry is a sign from Allah. He doesn\'t light that flame in your heart without reason — something good is being prepared, even if you can\'t see it yet.',
      },
    ],

    EmotionType.angry: [
      {
        'fr': 'Je comprends que tu sois en colère — et cette colère est peut-être juste. Mais avant de réagir, prends un moment. Allah aime ceux qui maîtrisent leur colère, pas ceux qui l\'éteignent.',
        'ar': 'أفهم أنك غاضب — وربما هذا الغضب في محله. لكن قبل أن تتصرف، خذ لحظة. الله يحب من يُمسك غضبه، لا من يكبته.',
        'darija': 'كنفهم بلي راك معصب — وربما الغضب هاد مزيان. ولكن قبل ما تدير شي، خد لحظة. الله كيحب لي كيكظم الغيظ، ماشي لي كيكبتو.',
        'en': 'I understand you\'re angry — and that anger may be justified. But before you react, take a moment. Allah loves those who master their anger, not those who suppress it.',
      },
      {
        'fr': 'Quand la colère est là, dis أعوذ بالله من الشيطان الرجيم. Pas par superstition — mais parce que ça te rappelle que tu as le choix de ta réaction.',
        'ar': 'حين يكون الغضب حاضرًا، قل: أعوذ بالله من الشيطان الرجيم. ليس خرافةً — بل لأنه يذكّرك بأن لديك خيارًا في ردّ فعلك.',
        'darija': 'ملي كيكون الغضب موجود، قول: أعوذ بالله من الشيطان الرجيم. ماشي خرافة — ولكن لأنها كتذكّرك بلي عندك الاختيار في ردّ فعلك.',
        'en': 'When anger is present, say أعوذ بالله من الشيطان الرجيم. Not by superstition — but because it reminds you that you have a choice in your reaction.',
      },
    ],

    EmotionType.neutral: [
      {
        'fr': 'Je suis là pour toi, dans ce moment. Allah est proche de ceux qui L\'invoquent — et Sa miséricorde précède tout le reste.',
        'ar': 'أنا هنا من أجلك في هذه اللحظة. الله قريب ممن يدعونه — ورحمته تسبق كل شيء آخر.',
        'darija': 'أنا هنا معاك في هاد اللحظة. الله قريب من لي كيدعيه — ورحمتو كتسبق كل شي آخر.',
        'en': 'I\'m here for you in this moment. Allah is close to those who call upon Him — and His mercy precedes everything else.',
      },
      {
        'fr': 'Chaque conversation ici est une occasion de se rapprocher d\'Allah. Parle-moi de ce que tu as sur le cœur.',
        'ar': 'كل محادثة هنا هي فرصة للتقرّب من الله. حدّثني عمّا في قلبك.',
        'darija': 'كل محادثة هنا هي فرصة للتقرب من الله. حكيلي على اللي عندك في قلبك.',
        'en': 'Every conversation here is an opportunity to draw closer to Allah. Tell me what\'s on your heart.',
      },
    ],

    EmotionType.calm: [
      {
        'fr': 'Cette paix que tu ressens est un don d\'Allah. Profite-en pour te connecter à Lui — les moments de calme sont les meilleurs pour le dhikr et la réflexion.',
        'ar': 'هذا السكينة التي تشعر بها هي هبة من الله. استغلها للتقرب منه — لحظات الهدوء هي أفضل وقت للذكر والتأمل.',
        'darija': 'هاد الطمأنينة لي كتحس بيها هي هدية من الله. تاخد بيها باش تتقرب منه — اللحظات ديال الهدوء هي أحسن وقت للذكر والتأمل.',
        'en': 'This peace you feel is a gift from Allah. Use it to connect with Him — moments of calm are the best time for dhikr and reflection.',
      },
    ],
  };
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
