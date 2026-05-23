import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/message.dart';

final quranServiceProvider = Provider<QuranService>((ref) => QuranService());

class QuranService {
  // Map émotion/topic → clés de versets
  static const Map<String, List<String>> _emotionVerseMap = {
    'anxious': ['2:286', '94:5', '94:6', '3:139', '65:3'],
    'sad':     ['12:87', '39:53', '2:186', '2:286', '3:139'],
    'lost':    ['2:256', '6:125', '17:9', '2:2', '39:53'],
    'grateful':['14:7', '55:13', '31:12', '2:152', '7:180'],
    'hopeful': ['39:53', '15:56', '94:5', '94:6', '12:87'],
    'angry':   ['3:134', '41:34', '7:199', '2:45'],
    'lonely':  ['2:186', '50:16', '9:40', '13:28'],
    'general': ['2:255', '112:1', '1:1', '3:173', '65:3'],
    'study':   ['20:114', '96:1', '58:11', '2:286'],
    'family':  ['17:23', '4:36', '31:14'],
    'rizq':    ['65:3', '11:6', '51:58', '2:286'],
    'prayer':  ['2:45', '13:28', '29:45'],
    'marriage':['30:21', '4:36', '17:23'],
    'future':  ['65:3', '8:30', '31:34', '2:286'],
    'health':  ['26:80', '10:57', '2:286'],
    'grief':   ['2:156', '94:5', '39:53', '2:286'],
  };

  // Base de données locale : clé → [surah_name, arabic, traduction_fr]
  static const Map<String, List<String>> _verseDatabase = {
    '1:1': [
      'Al-Fatiha',
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'Au nom d\'Allah, le Tout Miséricordieux, le Très Miséricordieux.',
    ],
    '2:2': [
      'Al-Baqara',
      'ذَٰلِكَ الْكِتَابُ لَا رَيْبَ ۛ فِيهِ ۛ هُدًى لِّلْمُتَّقِينَ',
      'Ce livre, point de doute, est un guide pour les pieux.',
    ],
    '2:45': [
      'Al-Baqara',
      'وَاسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ ۚ وَإِنَّهَا لَكَبِيرَةٌ إِلَّا عَلَى الْخَاشِعِينَ',
      'Cherchez secours dans la patience et la prière. C\'est certes une chose difficile, sauf pour les humbles.',
    ],
    '2:152': [
      'Al-Baqara',
      'فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ',
      'Souvenez-vous de Moi, Je me souviendrai de vous. Soyez reconnaissants envers Moi et ne soyez pas ingrats.',
    ],
    '2:156': [
      'Al-Baqara',
      'إِنَّا لِلَّهِ وَإِنَّا إِلَيْهِ رَاجِعُونَ',
      'Nous appartenons à Allah et c\'est à Lui que nous retournerons.',
    ],
    '2:186': [
      'Al-Baqara',
      'وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ ۖ أُجِيبُ دَعْوَةَ الدَّاعِ إِذَا دَعَانِ',
      'Et quand Mes serviteurs t\'interrogent sur Moi, alors Je suis tout proche. Je réponds à l\'appel de celui qui Me prie.',
    ],
    '2:255': [
      'Al-Baqara',
      'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ',
      'Allah ! Point de divinité à part Lui, le Vivant, Celui qui subsiste par Lui-même. Ni somnolence ni sommeil ne Le saisissent.',
    ],
    '2:256': [
      'Al-Baqara',
      'لَا إِكْرَاهَ فِي الدِّينِ ۖ قَد تَّبَيَّنَ الرُّشْدُ مِنَ الْغَيِّ',
      'Nulle contrainte en religion ! Car le bon chemin s\'est distingué de l\'égarement.',
    ],
    '2:286': [
      'Al-Baqara',
      'لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا',
      'Allah ne charge aucune âme au-delà de sa capacité.',
    ],
    '3:173': [
      'Al-Imran',
      'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
      'Allah nous suffit et Il est le meilleur Garant.',
    ],
    '3:134': [
      'Al-Imran',
      'وَالْكَاظِمِينَ الْغَيْظَ وَالْعَافِينَ عَنِ النَّاسِ ۗ وَاللَّهُ يُحِبُّ الْمُحْسِنِينَ',
      'Et ceux qui refrènent leur colère et qui pardonnent à autrui. Et Allah aime ceux qui font le bien.',
    ],
    '3:139': [
      'Al-Imran',
      'وَلَا تَهِنُوا وَلَا تَحْزَنُوا وَأَنتُمُ الْأَعْلَوْنَ إِن كُنتُم مُّؤْمِنِينَ',
      'Ne vous découragez pas et ne vous attristez pas : vous serez les plus élevés, si vous êtes de vrais croyants.',
    ],
    '4:28': [
      'An-Nisa',
      'وَخُلِقَ الْإِنسَانُ ضَعِيفًا',
      'L\'être humain a été créé faible.',
    ],
    '4:36': [
      'An-Nisa',
      'وَاعْبُدُوا اللَّهَ وَلَا تُشْرِكُوا بِهِ شَيْئًا ۖ وَبِالْوَالِدَيْنِ إِحْسَانًا',
      'Adorez Allah et ne Lui associez rien. Et soyez bons envers vos parents.',
    ],
    '6:125': [
      'Al-Anam',
      'فَمَن يُرِدِ اللَّهُ أَن يَهْدِيَهُ يَشْرَحْ صَدْرَهُ لِلْإِسْلَامِ',
      'Celui qu\'Allah veut guider, Il lui ouvre la poitrine à l\'Islam.',
    ],
    '7:180': [
      'Al-Araf',
      'وَلِلَّهِ الْأَسْمَاءُ الْحُسْنَىٰ فَادْعُوهُ بِهَا',
      'À Allah appartiennent les plus beaux noms. Invoquez-Le par ces noms.',
    ],
    '7:199': [
      'Al-Araf',
      'خُذِ الْعَفْوَ وَأْمُرْ بِالْعُرْفِ وَأَعْرِضْ عَنِ الْجَاهِلِينَ',
      'Pratique l\'indulgence, ordonne ce qui est convenable et éloigne-toi des ignorants.',
    ],
    '8:30': [
      'Al-Anfal',
      'وَاللَّهُ خَيْرُ الْمَاكِرِينَ',
      'Et Allah est le Meilleur des stratèges.',
    ],
    '9:40': [
      'At-Tawba',
      'إِنَّ اللَّهَ مَعَنَا',
      'Assurément, Allah est avec nous.',
    ],
    '10:57': [
      'Yunus',
      'يَا أَيُّهَا النَّاسُ قَدْ جَاءَتْكُم مَّوْعِظَةٌ مِّن رَّبِّكُمْ وَشِفَاءٌ لِّمَا فِي الصُّدُورِ',
      'Ô gens ! Il vous est venu une exhortation de votre Seigneur, une guérison pour ce qui est dans les poitrines.',
    ],
    '11:6': [
      'Hud',
      'وَمَا مِن دَابَّةٍ فِي الْأَرْضِ إِلَّا عَلَى اللَّهِ رِزْقُهَا',
      'Il n\'existe pas de créature sur terre dont Allah ne Se soit chargé de la subsistance.',
    ],
    '12:87': [
      'Yusuf',
      'إِنَّهُ لَا يَيْأَسُ مِن رَّوْحِ اللَّهِ إِلَّا الْقَوْمُ الْكَافِرُونَ',
      'Ne désespère de la miséricorde d\'Allah que le peuple des incrédules.',
    ],
    '13:28': [
      'Ar-Rad',
      'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
      'C\'est par le rappel d\'Allah que les cœurs se tranquillisent.',
    ],
    '14:7': [
      'Ibrahim',
      'لَئِن شَكَرْتُمْ لَأَزِيدَنَّكُمْ ۖ وَلَئِن كَفَرْتُمْ إِنَّ عَذَابِي لَشَدِيدٌ',
      'Si vous êtes reconnaissants, J\'augmenterai certes vos bienfaits. Mais si vous êtes ingrats, Mon châtiment est sévère.',
    ],
    '15:56': [
      'Al-Hijr',
      'قَالَ وَمَن يَقْنَطُ مِن رَّحْمَةِ رَبِّهِ إِلَّا الضَّالُّونَ',
      'Qui donc désespère de la miséricorde de son Seigneur, sinon les égarés ?',
    ],
    '17:9': [
      'Al-Isra',
      'إِنَّ هَٰذَا الْقُرْآنَ يَهْدِي لِلَّتِي هِيَ أَقْوَمُ',
      'Ce Coran guide vers ce qui est le plus droit.',
    ],
    '17:23': [
      'Al-Isra',
      'وَقَضَىٰ رَبُّكَ أَلَّا تَعْبُدُوا إِلَّا إِيَّاهُ وَبِالْوَالِدَيْنِ إِحْسَانًا',
      'Ton Seigneur a décrété que vous n\'adoriez que Lui et que vous soyez bons envers vos parents.',
    ],
    '20:114': [
      'Ta-Ha',
      'رَّبِّ زِدْنِي عِلْمًا',
      'Mon Seigneur, augmente ma science.',
    ],
    '26:80': [
      'Ash-Shuara',
      'وَإِذَا مَرِضْتُ فَهُوَ يَشْفِينِ',
      'Et quand je suis malade, c\'est Lui qui me guérit.',
    ],
    '29:45': [
      'Al-Ankabut',
      'إِنَّ الصَّلَاةَ تَنْهَىٰ عَنِ الْفَحْشَاءِ وَالْمُنكَرِ ۗ وَلَذِكْرُ اللَّهِ أَكْبَرُ',
      'La prière préserve de la turpitude et de l\'acte blâmable. Et le rappel d\'Allah est plus grand encore.',
    ],
    '30:21': [
      'Ar-Rum',
      'وَمِنْ آيَاتِهِ أَنْ خَلَقَ لَكُم مِّنْ أَنفُسِكُمْ أَزْوَاجًا لِّتَسْكُنُوا إِلَيْهَا وَجَعَلَ بَيْنَكُم مَّوَدَّةً وَرَحْمَةً',
      'Parmi Ses signes : Il a créé pour vous, de vous-mêmes, des épouses pour que vous viviez en tranquillité avec elles, et Il a mis entre vous affection et miséricorde.',
    ],
    '31:12': [
      'Luqman',
      'وَمَن يَشْكُرْ فَإِنَّمَا يَشْكُرُ لِنَفْسِهِ ۖ وَمَن كَفَرَ فَإِنَّ اللَّهَ غَنِيٌّ حَمِيدٌ',
      'Quiconque est reconnaissant ne l\'est que pour son propre bien. Et quiconque est ingrat — Allah Se suffit à Lui-même.',
    ],
    '31:14': [
      'Luqman',
      'وَوَصَّيْنَا الْإِنسَانَ بِوَالِدَيْهِ حَمَلَتْهُ أُمُّهُ وَهْنًا عَلَىٰ وَهْنٍ',
      'Nous avons commandé à l\'homme d\'être bon envers ses parents. Sa mère l\'a porté, dans la faiblesse et l\'épuisement.',
    ],
    '31:34': [
      'Luqman',
      'وَمَا تَدْرِي نَفْسٌ مَّاذَا تَكْسِبُ غَدًا',
      'Nul ne sait ce qu\'il acquerra demain.',
    ],
    '39:53': [
      'Az-Zumar',
      'قُلْ يَا عِبَادِيَ الَّذِينَ أَسْرَفُوا عَلَىٰ أَنفُسِهِمْ لَا تَقْنَطُوا مِن رَّحْمَةِ اللَّهِ',
      'Dis : Ô Mes serviteurs qui avez commis des excès envers vous-mêmes, ne désespérez pas de la miséricorde d\'Allah.',
    ],
    '41:34': [
      'Fussilat',
      'ادْفَعْ بِالَّتِي هِيَ أَحْسَنُ فَإِذَا الَّذِي بَيْنَكَ وَبَيْنَهُ عَدَاوَةٌ كَأَنَّهُ وَلِيٌّ حَمِيمٌ',
      'Repousse le mal par ce qui est meilleur. Alors celui avec qui tu avais une inimitié deviendra comme un ami chaleureux.',
    ],
    '50:16': [
      'Qaf',
      'وَنَحْنُ أَقْرَبُ إِلَيْهِ مِنْ حَبْلِ الْوَرِيدِ',
      'Et Nous sommes plus proche de lui que sa veine jugulaire.',
    ],
    '51:58': [
      'Adh-Dhariyat',
      'إِنَّ اللَّهَ هُوَ الرَّزَّاقُ ذُو الْقُوَّةِ الْمَتِينُ',
      'Certes, Allah est le Grand Pourvoyeur, le Détenteur de la Force, l\'Inébranlable.',
    ],
    '55:13': [
      'Ar-Rahman',
      'فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ',
      'Laquelle des grâces de votre Seigneur nierez-vous ?',
    ],
    '58:11': [
      'Al-Mujadila',
      'يَرْفَعِ اللَّهُ الَّذِينَ آمَنُوا مِنكُمْ وَالَّذِينَ أُوتُوا الْعِلْمَ دَرَجَاتٍ',
      'Allah élève en degrés ceux d\'entre vous qui croient et ceux à qui le savoir a été accordé.',
    ],
    '65:3': [
      'At-Talaq',
      'وَمَن يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ ۚ إِنَّ اللَّهَ بَالِغُ أَمْرِهِ',
      'Quiconque s\'en remet à Allah, Il lui suffit. Allah accomplit certes Son dessein.',
    ],
    '94:5': [
      'Al-Inshirah',
      'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا',
      'Certes, avec la difficulté vient la facilité.',
    ],
    '94:6': [
      'Al-Inshirah',
      'إِنَّ مَعَ الْعُسْرِ يُسْرًا',
      'Assurément, avec la difficulté vient la facilité.',
    ],
    '96:1': [
      'Al-Alaq',
      'اقْرَأْ بِاسْمِ رَبِّكَ الَّذِي خَلَقَ',
      'Lis au nom de ton Seigneur qui a créé.',
    ],
    '112:1': [
      'Al-Ikhlas',
      'قُلْ هُوَ اللَّهُ أَحَدٌ',
      'Dis : Il est Allah, Unique.',
    ],
  };

  VerseResponse? findRelevantVerse({
    required EmotionType emotion,
    required String topic,
    required String language,
  }) {
    final verseList = _emotionVerseMap[topic] ??
        _emotionVerseMap[emotion.name] ??
        _emotionVerseMap['general']!;

    final shuffled = [...verseList]..shuffle();

    for (final key in shuffled) {
      final data = _verseDatabase[key];
      if (data != null) {
        final parts = key.split(':');
        final surah = int.parse(parts[0]);
        final ayah = int.parse(parts[1]);
        return VerseResponse(
          surah: data[0],
          surahNumber: surah,
          verseNumber: ayah,
          arabicText: data[1],
          translationFr: data[2],
          translationEn: data[2],
          explanation: '',
          spiritualReminder: '',
          dua: _getDuaForContext(emotion, topic),
          recitationUrl: _recitationUrl(surah, ayah),
        );
      }
    }

    return _getFallbackVerse(emotion);
  }

  static String _recitationUrl(int surah, int ayah) {
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return 'https://everyayah.com/data/Alafasy_128kbps/$s$a.mp3';
  }

  VerseResponse _getFallbackVerse(EmotionType emotion) {
    return VerseResponse(
      surah: 'Al-Baqara',
      surahNumber: 2,
      verseNumber: 286,
      arabicText: 'لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا',
      translationFr: 'Allah ne charge aucune âme au-delà de sa capacité.',
      translationEn: 'Allah does not burden a soul beyond that it can bear.',
      explanation: '',
      spiritualReminder: '',
      dua: _getDuaForContext(emotion, 'general'),
    );
  }

  String _getDuaForContext(EmotionType emotion, String topic) {
    // Duas spécifiques au topic (priorité sur l'émotion)
    switch (topic) {
      case 'study':
        return 'رَبِّ زِدْنِي عِلْمًا وَارْزُقْنِي فَهْمًا\n'
            '"Seigneur, augmente ma science et accorde-moi la compréhension."\n\n'
            'اللَّهُمَّ لَا سَهْلَ إِلَّا مَا جَعَلْتَهُ سَهْلًا\n'
            '"Ô Allah, rien n\'est facile sauf ce que Tu rends facile."';
      case 'rizq':
        return 'اللَّهُمَّ اكْفِنِي بِحَلَالِكَ عَنْ حَرَامِكَ وَأَغْنِنِي بِفَضْلِكَ عَمَّنْ سِوَاكَ\n'
            '"Ô Allah, rends-moi suffisant par ce qui est licite, et enrichis-moi par Ta grâce."';
      case 'health':
        return 'اللَّهُمَّ رَبَّ النَّاسِ أَذْهِبِ الْبَأْسَ اشْفِ أَنْتَ الشَّافِي لَا شِفَاءَ إِلَّا شِفَاؤُكَ\n'
            '"Ô Allah, Seigneur des hommes, écarte la souffrance. Guéris — Tu es le Guérisseur, il n\'y a de guérison que la Tienne."';
      case 'family':
        return 'رَبِّ اغْفِرْ لِي وَلِوَالِدَيَّ وَارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا\n'
            '"Seigneur, pardonne-moi et pardonne à mes parents. Prends-les en miséricorde comme ils m\'ont élevé tout petit."';
      case 'marriage':
        return 'رَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ أَعْيُنٍ وَاجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا\n'
            '"Seigneur, accorde-nous de nos époux et descendants ce qui réjouit nos yeux, et fais de nous un guide pour les pieux."';
      case 'grief':
        return 'إِنَّا لِلَّهِ وَإِنَّا إِلَيْهِ رَاجِعُونَ — اللَّهُمَّ آجُرْنِي فِي مُصِيبَتِي وَأَخْلِفْ لِي خَيْرًا مِنْهَا\n'
            '"Nous appartenons à Allah et c\'est à Lui que nous retournons. Ô Allah, récompense-moi dans mon épreuve et donne-moi ce qui est meilleur."';
      case 'prayer':
        return 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ\n'
            '"Ô Allah, aide-moi à Te rappeler, à T\'être reconnaissant et à T\'adorer comme il se doit."';
    }

    // Duas selon l'émotion
    return switch (emotion) {
      EmotionType.anxious =>
        'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ وَأَعُوذُ بِكَ مِنَ الْعَجْزِ وَالْكَسَلِ\n'
        '"Ô Allah, je cherche refuge en Toi contre l\'inquiétude, la tristesse, l\'impuissance et la paresse."',
      EmotionType.sad =>
        'اللَّهُمَّ رَحْمَتَكَ أَرْجُو فَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ وَأَصْلِحْ لِي شَأْنِي كُلَّهُ\n'
        '"Ô Allah, c\'est en Ta miséricorde que j\'espère. Ne me laisse pas à moi-même un seul instant, et améliore toutes mes affaires."',
      EmotionType.lost =>
        'اللَّهُمَّ اهْدِنِي لِأَحْسَنِ الْأَخْلَاقِ وَالْأَعْمَالِ لَا يَهْدِي لِأَحْسَنِهَا إِلَّا أَنْتَ\n'
        '"Ô Allah, guide-moi vers les meilleures conduites et actions — nul ne guide vers leur meilleur sauf Toi."',
      EmotionType.grateful =>
        'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ\n'
        '"Ô Allah, aide-moi à Te rappeler, à T\'être reconnaissant et à T\'adorer comme il se doit."',
      EmotionType.lonely =>
        'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ أَصْلِحْ لِي شَأْنِي كُلَّهُ\n'
        '"Ô Toi le Vivant, Toi qui fais subsister toutes choses, c\'est en Ta miséricorde que je cherche secours. Améliore toutes mes affaires."',
      EmotionType.hopeful =>
        'اللَّهُمَّ لَا سَهْلَ إِلَّا مَا جَعَلْتَهُ سَهْلًا وَأَنْتَ تَجْعَلُ الْحَزْنَ إِذَا شِئْتَ سَهْلًا\n'
        '"Ô Allah, rien n\'est facile sauf ce que Tu rends facile, et Tu peux rendre facile ce qui est difficile."',
      EmotionType.angry =>
        'اللَّهُمَّ أَذْهِبْ عَنِّي غَيْظِي وَبَارِكْ لِي فِي أَمْرِي\n'
        '"Ô Allah, fais disparaître ma colère et bénis mes affaires."',
      _ =>
        'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ\n'
        '"Ô Allah, je T\'implore de m\'accorder le pardon et la bien-être en ce monde et dans l\'au-delà."',
    };
  }
}
