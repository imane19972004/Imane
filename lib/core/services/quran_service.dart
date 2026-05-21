import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/message.dart';

final quranServiceProvider = Provider<QuranService>((ref) => QuranService());

class QuranService {
  final Dio _dio;

  // API Quran.com v4
  static const String _baseUrl = 'https://api.quran.com/api/v4';

  // Map émotion → versets pertinents (surah:ayah)
  static const Map<String, List<String>> _emotionVerseMap = {
    'anxious': [
      '2:286',  // Allah ne charge pas une âme au-delà de ses capacités
      '94:5',   // Avec la difficulté vient la facilité
      '94:6',   // Avec la difficulté vient la facilité (répétition)
      '3:139',  // Ne vous découragez pas
      '65:3',   // Qui s'en remet à Allah, Il lui suffit
    ],
    'sad': [
      '12:87',  // Ne désespérez pas de la miséricorde d'Allah
      '39:53',  // Ô Mes serviteurs... ne désespérez pas
      '94:5',   // Avec la difficulté vient la facilité
      '2:286',  // Allah ne charge pas une âme...
    ],
    'lost': [
      '2:256',  // Pas de contrainte en religion
      '6:125',  // Celui qu'Allah veut guider...
      '17:9',   // Ce Coran guide vers ce qui est plus droit
      '2:2',    // Ce livre, point de doute...
    ],
    'grateful': [
      '14:7',   // Si vous êtes reconnaissants, J'augmenterai
      '55:13',  // Laquelle des grâces de votre Seigneur nierez-vous
      '31:12',  // La sagesse — être reconnaissant à Allah
    ],
    'hopeful': [
      '39:53',  // Ne désespérez pas de la miséricorde d'Allah
      '15:56',  // Qui donc désespère de la miséricorde de son Seigneur
      '94:5',   // Avec la difficulté vient la facilité
    ],
    'angry': [
      '3:134',  // Ceux qui refrènent leur colère
      '41:34',  // Repousse le mal par ce qui est meilleur
      '7:199',  // Pratique l'indulgence, ordonne ce qui est convenable
    ],
    'lonely': [
      '2:186',  // Je suis proche, Je réponds à l'appel
      '50:16',  // Nous sommes plus proche de lui que sa veine jugulaire
      '9:40',   // Allah est avec nous
    ],
    'general': [
      '2:255',  // Ayat al-Kursi
      '112:1',  // Al-Ikhlas
      '1:1',    // Al-Fatiha
    ],
    'study': [
      '20:114', // Seigneur, accroît ma science
      '96:1',   // Lis au nom de ton Seigneur
      '58:11',  // Allah élève ceux qui croient et ceux à qui la science a été donnée
    ],
    'family': [
      '17:23',  // Ton Seigneur a décrété... soyez bons envers les parents
      '4:36',   // Adorez Allah... soyez bons envers les parents
      '31:14',  // Nous avons recommandé à l'homme [la bonté envers] ses parents
    ],
    'rizq': [
      '65:3',   // Qui s'en remet à Allah, Il lui suffit
      '11:6',   // Pas de créature sur terre qui ne tienne d'Allah sa subsistance
      '51:58',  // Allah est le Grand Pourvoyeur
    ],
    'prayer': [
      '2:45',   // Cherchez secours dans la patience et la prière
      '13:28',  // C'est par le rappel d'Allah que les cœurs se tranquillisent
      '29:45',  // La prière préserve de la turpitude et de l'acte blâmable
    ],
    'future': [
      '65:3',   // Qui s'en remet à Allah, Il lui suffit
      '8:30',   // Allah est le Meilleur des stratèges
      '31:34',  // Nul ne sait ce qu'il acquerra demain
    ],
    'health': [
      '26:80',  // Et quand je suis malade, c'est Lui qui me guérit
      '10:57',  // Un exhortation de votre Seigneur, une guérison pour ce qui est dans les cœurs
    ],
    'grief': [
      '2:156',  // Innā lillāhi wa innā ilayhi rāji'ūn
      '94:5',   // Avec la difficulté vient la facilité
      '2:286',  // Allah ne charge pas une âme...
    ],
  };

  QuranService()
      : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
        ));

  Future<VerseResponse?> findRelevantVerse({
    required EmotionType emotion,
    required String topic,
    required String language,
  }) async {
    try {
      // Cherche d'abord par topic, sinon par émotion
      final verseList = _emotionVerseMap[topic] ?? _emotionVerseMap[emotion.name] ?? _emotionVerseMap['general']!;
      final verseRef = (verseList..shuffle()).first;
      final parts = verseRef.split(':');
      final surahNum = int.parse(parts[0]);
      final ayahNum = int.parse(parts[1]);

      return await _fetchVerse(surahNum, ayahNum, language);
    } catch (e) {
      return _getFallbackVerse(emotion);
    }
  }

  Future<VerseResponse?> _fetchVerse(int surah, int ayah, String language) async {
    final translations = <String, int>{
      'fr': 136,   // French - Muhammad Hamidullah
      'en': 131,   // English - Dr. Mustafa Khattab
      'ar': 131,   // Arabic tafsir
      'darija': 136, // Use French for Darija
    };
    final translationId = translations[language] ?? 136;

    final response = await _dio.get(
      '$_baseUrl/verses/by_key/$surah:$ayah',
      queryParameters: {
        'language': language == 'ar' ? 'ar' : 'fr',
        'words': false,
        'translations': translationId,
        'audio': 7, // Mishary Rashid Alafasy
        'fields': 'text_uthmani,verse_key',
      },
    );

    final data = response.data;
    final verse = data['verse'];
    final arabic = verse['text_uthmani'] as String;
    final translations2 = (verse['translations'] as List<dynamic>?) ?? [];
    final translation = translations2.isNotEmpty
        ? (translations2.first['text'] as String? ?? '')
        : '';

    // Nettoyage HTML basique
    final cleanTranslation = translation.replaceAll(RegExp(r'<[^>]*>'), '');

    final surahNames = _surahNames[surah] ?? 'Al-Quran';

    return VerseResponse(
      surah: surahNames,
      surahNumber: surah,
      verseNumber: ayah,
      arabicText: arabic,
      translationFr: cleanTranslation,
      translationEn: cleanTranslation,
      explanation: '',
      spiritualReminder: '',
      dua: _getDuaForContext(EmotionType.neutral),
      recitationUrl: 'https://verses.quran.com/${surah}_${ayah}.mp3',
    );
  }

  VerseResponse _getFallbackVerse(EmotionType emotion) {
    return VerseResponse(
      surah: 'Al-Inshirah',
      surahNumber: 94,
      verseNumber: 5,
      arabicText: 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا',
      translationFr: 'Certes, avec la difficulté vient la facilité.',
      translationEn: 'So, verily, with every difficulty, there is relief.',
      explanation:
          'Allah nous rappelle que toute épreuve est temporaire et qu\'une facilité l\'accompagne toujours.',
      spiritualReminder:
          'Même dans les moments les plus sombres, la lumière d\'Allah est présente. Chaque difficulté porte en elle-même une facilité promise par Allah.',
      dua: _getDuaForContext(emotion),
    );
  }

  String _getDuaForContext(EmotionType emotion) {
    return switch (emotion) {
      EmotionType.anxious =>
        'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ\nAllāhumma innī a'ūdhu bika min al-hammi wal-ḥazan\n"Ô Allah, je cherche refuge en Toi contre l\'inquiétude et la tristesse."',
      EmotionType.sad =>
        'لَا إِلَهَ إِلَّا اللهُ الْعَظِيمُ الْحَلِيمُ\nLā ilāha illā allāhu al-'aẓīmu al-ḥalīm\n"Il n\'y a de divinité qu\'Allah, le Grand, le Doux."',
      EmotionType.lost =>
        'اللَّهُمَّ اهْدِنِي وَسَدِّدْنِي\nAllāhumma ihdinī wa saddidnī\n"Ô Allah, guide-moi et dirige-moi."',
      EmotionType.grateful =>
        'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ\nAl-ḥamdu lillāhi rabbi l-'ālamīn\n"Toute louange appartient à Allah, Seigneur de l\'univers."',
      EmotionType.lonely =>
        'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ\nḤasbunā allāhu wa ni'ma l-wakīl\n"Allah nous suffit, Il est le meilleur Garant."',
      _ =>
        'اللَّهُمَّ آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً\n"Ô Allah, accorde-nous le bien en ce monde et le bien dans l\'au-delà."',
    };
  }

  static const Map<int, String> _surahNames = {
    1: 'Al-Fatiha', 2: 'Al-Baqara', 3: 'Āl 'Imrān', 4: 'An-Nisa',
    6: 'Al-An'am', 7: 'Al-A\'raf', 8: 'Al-Anfal', 9: 'At-Tawba',
    10: 'Yunus', 11: 'Hud', 12: 'Yusuf', 13: 'Ar-Ra\'d',
    14: 'Ibrahim', 15: 'Al-Hijr', 17: 'Al-Isra', 20: 'Ta-Ha',
    26: 'Ash-Shu\'ara', 29: 'Al-'Ankabut', 31: 'Luqman', 39: 'Az-Zumar',
    41: 'Fussilat', 50: 'Qaf', 51: 'Adh-Dhariyat', 55: 'Ar-Rahman',
    58: 'Al-Mujadila', 65: 'At-Talaq', 94: 'Al-Inshirah',
    96: 'Al-'Alaq', 112: 'Al-Ikhlas',
  };
}
