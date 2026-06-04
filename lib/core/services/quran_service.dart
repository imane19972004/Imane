import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/message.dart';

final quranServiceProvider = Provider<QuranService>((ref) => QuranService());

class QuranService {
  // Anti-répétition : garde les 5 derniers versets utilisés
  final List<String> _recentKeys = [];

  // ─── Base de données des versets ─────────────────────────────────────────
  // Structure : clé → {surah, arabic, fr, explanation, reminder, keywords, emotions, topics, weight}
  // weight: 1=générique, 2=moyen, 3=très spécifique (préféré)

  static final Map<String, Map<String, dynamic>> _verses = {

    // ══════════════════ ANXIÉTÉ / STRESS ══════════════════

    '2:286': {
      'surah': 'Al-Baqara', 's': 2, 'a': 286,
      'arabic': 'لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا',
      'fr': 'Allah ne charge aucune âme au-delà de sa capacité.',
      'explanation': 'Tu n\'as pas à tout porter seul(e). Allah sait exactement où sont tes limites — et Il ne t\'en donnera jamais plus que ce que tu peux vraiment supporter.',
      'reminder': 'Ce que tu traverses est à ta mesure. Tu es plus fort(e) que tu ne le crois.',
      'keywords': ['trop', 'lourd', 'épuisé', 'débordé', 'pression', 'impossible', 'plus la force', 'bezzaf', 'ma9der', 'fatigué', 'overwhelmed', 'too much'],
      'emotions': ['anxious', 'sad'],
      'topics': ['general', 'study', 'rizq', 'health'],
      'weight': 1,
    },

    '94:5': {
      'surah': 'Al-Inshirah', 's': 94, 'a': 5,
      'arabic': 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا',
      'fr': 'Certes, avec la difficulté vient la facilité.',
      'explanation': 'Ce n\'est pas "après la difficulté" mais "avec" — pendant que tu souffres, la solution est déjà en train d\'arriver. Allah l\'a répété deux fois de suite dans le Coran pour que tu n\'en doutes jamais.',
      'reminder': 'Ta situation n\'est pas permanente. Le changement est déjà en route.',
      'keywords': ['difficile', 'dur', 'galère', 's3iba', 'hard', 'trouble', 'problema', 'mochkila', 'مشكل'],
      'emotions': ['anxious', 'sad', 'lost', 'hopeful'],
      'topics': ['general', 'study', 'rizq'],
      'weight': 2,
    },

    '65:3': {
      'surah': 'At-Talaq', 's': 65, 'a': 3,
      'arabic': 'وَمَن يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ ۚ إِنَّ اللَّهَ بَالِغُ أَمْرِهِ',
      'fr': 'Quiconque s\'en remet à Allah, Il lui suffit. Allah accomplit certes Son dessein.',
      'explanation': 'Tu peux tout planifier, tout contrôler — mais c\'est Allah qui décide du résultat. S\'en remettre à Lui n\'est pas de la faiblesse, c\'est la plus grande force.',
      'reminder': 'Fais ton maximum, puis confie le reste à Allah. Il ne laisse pas tomber ceux qui Lui font confiance.',
      'keywords': ['peur', 'résultat', 'avenir', 'futur', 'tawakkul', 'confiance', 'sais pas', 'ma3rafch', 'uncertain', 'worried', 'khayf'],
      'emotions': ['anxious', 'hopeful'],
      'topics': ['future', 'rizq', 'general'],
      'weight': 2,
    },

    '13:28': {
      'surah': 'Ar-Ra\'d', 's': 13, 'a': 28,
      'arabic': 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
      'fr': 'C\'est par le rappel d\'Allah que les cœurs se tranquillisent.',
      'explanation': 'Quand l\'anxiété monte et que rien ne calme — une seule chose fonctionne vraiment. Le dhikr n\'est pas une formule magique, c\'est une connexion réelle avec Celui qui tient ton cœur entre Ses mains.',
      'reminder': 'Essaie : pose-toi, ferme les yeux, et répète سبحان الله pendant 2 minutes. Observe ce qui se passe dans ta poitrine.',
      'keywords': ['cœur', 'calme', 'paix', 'tranquille', 'agité', 'repos', 'dzikr', 'dhikr', 'qalb', 'قلب', 'pace', 'calm', 'heart'],
      'emotions': ['anxious', 'lonely'],
      'topics': ['prayer', 'general'],
      'weight': 3,
    },

    '3:173': {
      'surah': 'Al-Imran', 's': 3, 'a': 173,
      'arabic': 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
      'fr': 'Allah nous suffit et Il est le meilleur Garant.',
      'explanation': 'Ibrahim ﷺ a dit cette phrase en étant jeté dans le feu. Muhammad ﷺ l\'a dite face à une armée. Elle a traversé les siècles parce qu\'elle touche quelque chose de profond : Allah est plus grand que tout ce qui nous fait peur.',
      'reminder': 'Répète حسبي الله ونعم الوكيل 7 fois. Les prophètes l\'ont fait — ça marche.',
      'keywords': ['peur', 'menace', 'seul', 'abandonné', 'face à', 'contre moi', 'khayf', 'worried', 'afraid', 'scared'],
      'emotions': ['anxious', 'lonely'],
      'topics': ['general'],
      'weight': 2,
    },

    '9:51': {
      'surah': 'At-Tawba', 's': 9, 'a': 51,
      'arabic': 'قُل لَّن يُصِيبَنَا إِلَّا مَا كَتَبَ اللَّهُ لَنَا',
      'fr': 'Dis : Rien ne nous atteindra en dehors de ce qu\'Allah a écrit pour nous.',
      'explanation': 'Tout ce qui t\'arrive a été écrit avant même ta naissance. Ce n\'est pas du fatalisme — c\'est la paix de savoir qu\'il n\'y a pas d\'accident dans ta vie. Chaque épreuve a un sens.',
      'reminder': 'Tu n\'aurais pas pu éviter ce qui t\'arrive. Mais tu peux choisir comment tu y réponds.',
      'keywords': ['destin', 'pourquoi moi', 'mektoub', 'maktub', 'hasard', 'injuste', 'qadar', 'écrit', 'destiny', 'why me'],
      'emotions': ['anxious', 'sad', 'angry'],
      'topics': ['general', 'health'],
      'weight': 3,
    },

    // ══════════════════ TRISTESSE / DÉPRIME ══════════════════

    '12:87': {
      'surah': 'Yusuf', 's': 12, 'a': 87,
      'arabic': 'إِنَّهُ لَا يَيْأَسُ مِن رَّوْحِ اللَّهِ إِلَّا الْقَوْمُ الْكَافِرُونَ',
      'fr': 'Ne désespère de la miséricorde d\'Allah que le peuple des incrédules.',
      'explanation': 'Yaqub ﷺ a dit cette phrase après avoir perdu son fils pendant des années, aveugle de chagrin — et pourtant il n\'a jamais désespéré. Si lui a tenu, tu peux tenir aussi.',
      'reminder': 'Tant que tu respires, il n\'est pas trop tard. La miséricorde d\'Allah n\'a pas de fin.',
      'keywords': ['désespoir', 'espoir', 'perdu espoir', 'à quoi bon', 'rien à faire', 'yass', 'fini', 'hopeless', 'give up', 'ma kaynch'],
      'emotions': ['sad', 'hopeful', 'lost'],
      'topics': ['general'],
      'weight': 3,
    },

    '39:53': {
      'surah': 'Az-Zumar', 's': 39, 'a': 53,
      'arabic': 'قُلْ يَا عِبَادِيَ الَّذِينَ أَسْرَفُوا عَلَىٰ أَنفُسِهِمْ لَا تَقْنَطُوا مِن رَّحْمَةِ اللَّهِ ۚ إِنَّ اللَّهَ يَغْفِرُ الذُّنُوبَ جَمِيعًا',
      'fr': 'Ô Mes serviteurs qui avez commis des excès envers vous-mêmes, ne désespérez pas de la miséricorde d\'Allah. Allah pardonne tous les péchés.',
      'explanation': 'Allah n\'a pas dit "quelques péchés" ou "les petits péchés" — Il a dit "tous". Ce verset s\'adresse directement à ceux qui pensent être trop loin pour être pardonnés. Il n\'y a pas de "trop loin".',
      'reminder': 'Quelle que soit ta situation, cette porte ne se ferme jamais tant que tu es en vie.',
      'keywords': ['péché', 'honte', 'faute', 'mal fait', 'repentir', 'tawba', 'pardon', 'guilty', 'trop tard', 'dnob', 'ذنب'],
      'emotions': ['sad', 'lost'],
      'topics': ['general'],
      'weight': 3,
    },

    '93:3': {
      'surah': 'Ad-Duha', 's': 93, 'a': 3,
      'arabic': 'مَا وَدَّعَكَ رَبُّكَ وَمَا قَلَىٰ',
      'fr': 'Ton Seigneur ne t\'a ni abandonné, ni pris en aversion.',
      'explanation': 'Ce verset a été révélé quand la révélation s\'était arrêtée et que le Prophète ﷺ pensait qu\'Allah l\'avait oublié. La réponse divine : "Je ne t\'ai pas abandonné." Ce message est aussi pour toi aujourd\'hui.',
      'reminder': 'Ce silence que tu ressens n\'est pas un abandon. Allah est là, même quand tu ne Le sens pas.',
      'keywords': ['abandonné', 'oublié', 'seul', 'Allah m\'entend pas', 'prière vide', 'silence', 'loin de dieu', 'abandoned', 'forgotten', 'wahd'],
      'emotions': ['sad', 'lonely'],
      'topics': ['general', 'prayer'],
      'weight': 3,
    },

    '57:23': {
      'surah': 'Al-Hadid', 's': 57, 'a': 23,
      'arabic': 'لِّكَيْلَا تَأْسَوْا عَلَىٰ مَا فَاتَكُمْ وَلَا تَفْرَحُوا بِمَا آتَاكُمْ',
      'fr': 'Afin que vous ne vous affligiez pas de ce que vous avez manqué, et que vous ne vous enorgueillissiez pas de ce qu\'Il vous a donné.',
      'explanation': 'Ce verset libère du poids du passé et de l\'inquiétude du futur. Ce que tu n\'as pas obtenu n\'était peut-être pas pour toi. Et ce que tu as — c\'est un cadeau, pas une performance.',
      'reminder': 'Lâche ce que tu n\'as pas eu. Il y a peut-être une sagesse que tu ne vois pas encore.',
      'keywords': ['regret', 'raté', 'perdu', 'occasion', 'passé', 'si seulement', 'j\'aurais dû', 'missed', 'lost opportunity', 'fawt'],
      'emotions': ['sad', 'lost'],
      'topics': ['general', 'future'],
      'weight': 3,
    },

    '2:153': {
      'surah': 'Al-Baqara', 's': 2, 'a': 153,
      'arabic': 'إِنَّ اللَّهَ مَعَ الصَّابِرِينَ',
      'fr': 'Assurément, Allah est avec les patients.',
      'explanation': 'Pas "Allah récompensera les patients après" — mais "Allah EST avec eux" maintenant, pendant l\'épreuve. La patience n\'est pas l\'absence de douleur, c\'est la présence d\'Allah dans ta douleur.',
      'reminder': 'Ta patience en ce moment est un acte d\'adoration. Tu es vu(e).',
      'keywords': ['patience', 'sabr', 'tenir', 'hold on', 'résister', 'صبر', 'courage', 'fort'],
      'emotions': ['sad', 'anxious'],
      'topics': ['general', 'health', 'grief'],
      'weight': 2,
    },

    // ══════════════════ SOLITUDE ══════════════════

    '2:186': {
      'surah': 'Al-Baqara', 's': 2, 'a': 186,
      'arabic': 'وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ ۖ أُجِيبُ دَعْوَةَ الدَّاعِ إِذَا دَعَانِ',
      'fr': 'Quand Mes serviteurs t\'interrogent sur Moi, Je suis tout proche. Je réponds à l\'appel de celui qui Me prie.',
      'explanation': 'Dans tout le Coran, quand Allah décrit quelque chose à propos de Lui-même, Il dit "Dis-leur que...". Ici seulement, Il répond directement, sans intermédiaire : "Je suis proche." Personne n\'est plus proche de toi qu\'Allah en ce moment.',
      'reminder': 'Tu n\'es jamais vraiment seul(e). Il t\'entend avant même que tu finisses ta phrase.',
      'keywords': ['seul', 'personne', 'wa7d', 'wahd', 'lonely', 'alone', 'isolated', 'نسيني', 'يسمعني', 'nobody', 'nobody cares'],
      'emotions': ['lonely', 'sad'],
      'topics': ['general'],
      'weight': 3,
    },

    '50:16': {
      'surah': 'Qaf', 's': 50, 'a': 16,
      'arabic': 'وَنَحْنُ أَقْرَبُ إِلَيْهِ مِنْ حَبْلِ الْوَرِيدِ',
      'fr': 'Nous sommes plus proche de lui que sa veine jugulaire.',
      'explanation': 'Allah est plus proche de toi que ton propre pouls. Cette veine au centre de ton cou — plus proche que ça. Tu peux Le trouver sans aller loin : Il est là, dans chaque battement de ton cœur.',
      'reminder': 'Pose la main sur ta poitrine. Ce battement — c\'est Son signe que tu n\'es jamais seul(e).',
      'keywords': ['proche', 'loin', 'distant', 'seul', 'wahd', 'alone', 'present', 'قريب', 'near'],
      'emotions': ['lonely'],
      'topics': ['general'],
      'weight': 3,
    },

    '40:60': {
      'surah': 'Ghafir', 's': 40, 'a': 60,
      'arabic': 'وَقَالَ رَبُّكُمُ ادْعُونِي أَسْتَجِبْ لَكُمْ',
      'fr': 'Votre Seigneur a dit : Invoquez-Moi, Je vous répondrai.',
      'explanation': 'C\'est une promesse, pas une possibilité. Allah n\'a pas dit "peut-être", Il a dit "Je vous répondrai". L\'invocation est le seul endroit où une créature peut demander directement à son Créateur — et Il a promis d\'écouter.',
      'reminder': 'Parle-Lui maintenant. Pas besoin de formule parfaite. Il comprend même ce que tu ne trouves pas les mots pour dire.',
      'keywords': ['dua', 'doua', 'prier', 'demander', 'invocation', 'appel', 'répond', 'exauce', 'يسمع', 'يستجيب'],
      'emotions': ['lonely', 'hopeful', 'anxious'],
      'topics': ['prayer'],
      'weight': 2,
    },

    // ══════════════════ ÉGARÉ / PERDU ══════════════════

    '6:125': {
      'surah': 'Al-An\'am', 's': 6, 'a': 125,
      'arabic': 'فَمَن يُرِدِ اللَّهُ أَن يَهْدِيَهُ يَشْرَحْ صَدْرَهُ لِلْإِسْلَامِ',
      'fr': 'Celui qu\'Allah veut guider, Il lui ouvre la poitrine à l\'Islam.',
      'explanation': 'La guidance ne vient pas toujours d\'un coup — elle commence souvent par une ouverture dans la poitrine. Si tu cherches, si tu te poses des questions, c\'est peut-être ce processus qui est déjà en train de se faire en toi.',
      'reminder': 'Le fait même de chercher Allah est une signe qu\'Il te cherche aussi.',
      'keywords': ['guidé', 'chemin', 'hida', 'hidaya', 'direction', 'voie', 'perdu', 'taih', 'guide me', 'هداية'],
      'emotions': ['lost'],
      'topics': ['general', 'prayer'],
      'weight': 3,
    },

    '17:9': {
      'surah': 'Al-Isra', 's': 17, 'a': 9,
      'arabic': 'إِنَّ هَٰذَا الْقُرْآنَ يَهْدِي لِلَّتِي هِيَ أَقْوَمُ',
      'fr': 'Ce Coran guide vers ce qui est le plus droit.',
      'explanation': 'Quand tu ne sais plus où aller ni quoi faire, le Coran n\'est pas juste un texte religieux — c\'est une boussole. Il a été envoyé pour exactement ces moments où tu te sens perdu(e).',
      'reminder': 'Ouvre le Coran à n\'importe quelle page. Lis. Quelque chose te parlera.',
      'keywords': ['perdu', 'dayé', 'taih', 'sais plus', 'direction', 'lost', 'confused', 'quoi faire', 'what to do'],
      'emotions': ['lost'],
      'topics': ['general'],
      'weight': 2,
    },

    '2:269': {
      'surah': 'Al-Baqara', 's': 2, 'a': 269,
      'arabic': 'يُؤْتِي الْحِكْمَةَ مَن يَشَاءُ ۚ وَمَن يُؤْتَ الْحِكْمَةَ فَقَدْ أُوتِيَ خَيْرًا كَثِيرًا',
      'fr': 'Il donne la sagesse à qui Il veut. Quiconque reçoit la sagesse a reçu un immense bien.',
      'explanation': 'Parfois on ne comprend pas pourquoi les choses arrivent. La sagesse — voir le sens derrière les épreuves — est un don d\'Allah. Demande-Lui cette sagesse, et Il peut l\'accorder.',
      'reminder': 'Tu n\'as pas à tout comprendre maintenant. La sagesse vient avec le temps et la confiance.',
      'keywords': ['comprends pas', 'pourquoi', 'sens', 'sagesse', 'hikma', 'hikme', 'compréhension', 'understand', 'why'],
      'emotions': ['lost', 'anxious'],
      'topics': ['general'],
      'weight': 2,
    },

    // ══════════════════ GRATITUDE / JOIE ══════════════════

    '14:7': {
      'surah': 'Ibrahim', 's': 14, 'a': 7,
      'arabic': 'لَئِن شَكَرْتُمْ لَأَزِيدَنَّكُمْ',
      'fr': 'Si vous êtes reconnaissants, J\'augmenterai certes vos bienfaits.',
      'explanation': 'La gratitude n\'est pas juste une belle attitude — c\'est un mécanisme : elle attire plus de bienfaits. Allah a promis l\'augmentation à celui qui reconnaît ses bénédictions.',
      'reminder': 'Nomme 3 choses pour lesquelles tu es reconnaissant(e) ce soir. Tu verras ta perspective changer.',
      'keywords': ['merci', 'shokran', 'hamdulillah', 'alhamdulillah', 'béni', 'chanceux', 'grateful', 'thankful', 'شكر', 'الحمد'],
      'emotions': ['grateful'],
      'topics': ['general'],
      'weight': 2,
    },

    '55:13': {
      'surah': 'Ar-Rahman', 's': 55, 'a': 13,
      'arabic': 'فَبِأَيِّ آلَاءِ رَبِّكُمَا تُكَذِّبَانِ',
      'fr': 'Laquelle des grâces de votre Seigneur nierez-vous ?',
      'explanation': 'Allah répète cette question 31 fois dans la sourate Ar-Rahman — une pour chaque catégorie de bienfaits. C\'est une invitation à l\'émerveillement, pas un reproche. Regarde autour de toi.',
      'reminder': 'Souffle. Vue. Famille. Santé. La liste est infinie si tu commences à compter.',
      'keywords': ['bénédiction', 'grâce', 'niama', 'نعمة', 'bien', 'beau', 'beautiful', 'gratitude', 'blessing'],
      'emotions': ['grateful', 'hopeful'],
      'topics': ['general'],
      'weight': 2,
    },

    '16:18': {
      'surah': 'An-Nahl', 's': 16, 'a': 18,
      'arabic': 'وَإِن تَعُدُّوا نِعْمَةَ اللَّهِ لَا تُحْصُوهَا',
      'fr': 'Si vous comptiez les bienfaits d\'Allah, vous ne sauriez les dénombrer.',
      'explanation': 'Les bienfaits d\'Allah sont littéralement innombrables. Parfois on est tellement concentré sur ce qu\'on n\'a pas qu\'on oublie tout ce qu\'on a déjà.',
      'reminder': 'Commence par l\'évidence : tu respires, tu lis, tu ressens. C\'est déjà immense.',
      'keywords': ['compte', 'bienfaits', 'richesse', 'bénédiction', 'tout ce que j\'ai', 'reconnaissance'],
      'emotions': ['grateful', 'hopeful'],
      'topics': ['general'],
      'weight': 1,
    },

    // ══════════════════ ESPOIR ══════════════════

    '15:56': {
      'surah': 'Al-Hijr', 's': 15, 'a': 56,
      'arabic': 'وَمَن يَقْنَطُ مِن رَّحْمَةِ رَبِّهِ إِلَّا الضَّالُّونَ',
      'fr': 'Qui donc désespère de la miséricorde de son Seigneur, sinon les égarés ?',
      'explanation': 'Désespérer de la miséricorde d\'Allah, c\'est ne pas Le connaître vraiment. Sa miséricorde est plus grande que tous tes péchés, toutes tes erreurs, toutes tes épreuves réunies.',
      'reminder': 'L\'espoir n\'est pas naïf — c\'est connaître qui est Allah.',
      'keywords': ['espoir', 'miséricorde', 'rahma', 'رحمة', 'hope', 'mercy', 'pardon'],
      'emotions': ['hopeful', 'sad'],
      'topics': ['general'],
      'weight': 2,
    },

    '94:7': {
      'surah': 'Al-Inshirah', 's': 94, 'a': 7,
      'arabic': 'فَإِذَا فَرَغْتَ فَانصَبْ',
      'fr': 'Une fois libéré, travaille avec ardeur.',
      'explanation': 'Allah ne dit pas "repose-toi" après l\'effort — Il dit "reprends l\'élan". Parce que le mouvement est une forme de guérison. Tu peux te lever et continuer.',
      'reminder': 'Un pas. Juste un. C\'est tout ce qu\'il faut pour recommencer.',
      'keywords': ['recommencer', 'relever', 'continuer', 'avancer', 'move on', 'forward', 'reprendre'],
      'emotions': ['hopeful', 'lost'],
      'topics': ['general', 'study', 'rizq'],
      'weight': 2,
    },

    '3:139': {
      'surah': 'Al-Imran', 's': 3, 'a': 139,
      'arabic': 'وَلَا تَهِنُوا وَلَا تَحْزَنُوا وَأَنتُمُ الْأَعْلَوْنَ إِن كُنتُم مُّؤْمِنِينَ',
      'fr': 'Ne vous découragez pas et ne vous attristez pas : vous serez les plus élevés si vous êtes de vrais croyants.',
      'explanation': 'Ce verset a été révélé après la bataille d\'Uhud, quand les musulmans avaient perdu et étaient blessés. Allah leur a dit : relevez-vous. La foi est plus forte que la défaite.',
      'reminder': 'Ta foi est ta dignité. Personne ne peut te l\'enlever.',
      'keywords': ['découragé', 'triste', 'battu', 'défaite', 'échoué', 'failed', 'gave up', 'décourage', 'ma3ndich'],
      'emotions': ['sad', 'hopeful'],
      'topics': ['general', 'study'],
      'weight': 2,
    },

    // ══════════════════ COLÈRE ══════════════════

    '3:134': {
      'surah': 'Al-Imran', 's': 3, 'a': 134,
      'arabic': 'وَالْكَاظِمِينَ الْغَيْظَ وَالْعَافِينَ عَنِ النَّاسِ ۗ وَاللَّهُ يُحِبُّ الْمُحْسِنِينَ',
      'fr': 'Et ceux qui refrènent leur colère et qui pardonnent à autrui. Allah aime ceux qui font le bien.',
      'explanation': 'Refréner la colère n\'est pas la refouler — c\'est la maîtriser. Et la récompense est immense : Allah aime ceux qui y parviennent. C\'est une forme de force, pas de faiblesse.',
      'reminder': 'Avant de répondre, prends une grande inspiration. Ta colère est valide. Ta réaction, toi tu la choisis.',
      'keywords': ['colère', 'énervé', 'furieux', 'rage', '3asban', 'za3fan', 'غضب', 'angry', 'mad', 'frustrated'],
      'emotions': ['angry'],
      'topics': ['general', 'family'],
      'weight': 3,
    },

    '41:34': {
      'surah': 'Fussilat', 's': 41, 'a': 34,
      'arabic': 'ادْفَعْ بِالَّتِي هِيَ أَحْسَنُ فَإِذَا الَّذِي بَيْنَكَ وَبَيْنَهُ عَدَاوَةٌ كَأَنَّهُ وَلِيٌّ حَمِيمٌ',
      'fr': 'Repousse le mal par ce qui est meilleur. Alors celui avec qui tu avais une inimitié deviendra comme un ami chaleureux.',
      'explanation': 'C\'est peut-être le verset le plus contre-intuitif du Coran — et le plus puissant. Répondre à la méchanceté par la bonté ne te rend pas naïf(ve), ça te rend fort(e). Et parfois, ça change vraiment les gens.',
      'reminder': 'La meilleure vengeance, c\'est ta propre élévation.',
      'keywords': ['injustice', 'traité mal', 'trahison', 'méchant', 'ennemi', 'pardon', 'trahit', 'betrayed', 'unfair'],
      'emotions': ['angry'],
      'topics': ['general', 'family'],
      'weight': 3,
    },

    '49:11': {
      'surah': 'Al-Hujurat', 's': 49, 'a': 11,
      'arabic': 'لَا يَسْخَرْ قَوْمٌ مِّن قَوْمٍ عَسَىٰ أَن يَكُونُوا خَيْرًا مِّنْهُمْ',
      'fr': 'Qu\'un groupe ne raille pas un autre groupe — ceux-ci sont peut-être meilleurs qu\'eux.',
      'explanation': 'Quand quelqu\'un te juge, te rabaisse ou te méprise : ils ne connaissent pas ta valeur aux yeux d\'Allah. Et Allah, Lui, la connaît parfaitement.',
      'reminder': 'Ce que les gens pensent de toi n\'est pas qui tu es vraiment.',
      'keywords': ['moqué', 'humilié', 'jugé', 'rabaissé', 'critique', 'people judge', 'mockery', 'bullying', 'mocked'],
      'emotions': ['angry', 'sad'],
      'topics': ['general'],
      'weight': 3,
    },

    // ══════════════════ RIZQ / TRAVAIL / ARGENT ══════════════════

    '11:6': {
      'surah': 'Hud', 's': 11, 'a': 6,
      'arabic': 'وَمَا مِن دَابَّةٍ فِي الْأَرْضِ إِلَّا عَلَى اللَّهِ رِزْقُهَا',
      'fr': 'Il n\'existe pas de créature sur terre dont Allah ne Se soit chargé de la subsistance.',
      'explanation': 'Chaque fourmi, chaque oiseau, chaque être — Allah S\'est personnellement chargé de les nourrir. Et toi, tu vaux bien plus qu\'une fourmi à Ses yeux.',
      'reminder': 'Ton rizq est garanti. La question n\'est pas "est-ce qu\'il viendra" mais "par quel chemin".',
      'keywords': ['argent', 'rizq', 'emploi', 'travail', 'chômage', 'dettes', 'pauvre', 'flous', 'money', 'job', 'work', 'رزق', 'فلوس'],
      'emotions': ['anxious', 'sad'],
      'topics': ['rizq'],
      'weight': 3,
    },

    '65:2': {
      'surah': 'At-Talaq', 's': 65, 'a': 2,
      'arabic': 'وَمَن يَتَّقِ اللَّهَ يَجْعَل لَّهُ مَخْرَجًا ۝ وَيَرْزُقْهُ مِنْ حَيْثُ لَا يَحْتَسِبُ',
      'fr': 'Quiconque craint Allah... Il lui ménagera une issue et le pourvoira d\'où il ne s\'y attend pas.',
      'explanation': 'La solution viendra d\'où tu ne l\'attends pas. Parfois Allah ferme une porte et en ouvre une qu\'on n\'avait même pas vu. La taqwa est la clé qui ouvre ces portes invisibles.',
      'reminder': 'Continue à faire ce qui est juste. La provision peut venir d\'un endroit inattendu.',
      'keywords': ['solution', 'issue', 'sortie', 'bloqué', 'inattendu', 'surprise', 'rizq', 'argent', 'provision'],
      'emotions': ['anxious', 'hopeful'],
      'topics': ['rizq', 'general'],
      'weight': 3,
    },

    '51:58': {
      'surah': 'Adh-Dhariyat', 's': 51, 'a': 58,
      'arabic': 'إِنَّ اللَّهَ هُوَ الرَّزَّاقُ ذُو الْقُوَّةِ الْمَتِينُ',
      'fr': 'Allah est le Grand Pourvoyeur, le Détenteur de la Force, l\'Inébranlable.',
      'explanation': 'Ar-Razzaq — le Pourvoyeur — est l\'un des plus beaux noms d\'Allah. Ce n\'est pas une de Ses caractéristiques parmi d\'autres : c\'est Son nom. C\'est qui Il est.',
      'reminder': 'Invoque Ar-Razzaq. Demande-Lui directement. Il est Al-Qawi : rien n\'est hors de Sa capacité.',
      'keywords': ['razzaq', 'provision', 'pourvoyeur', 'rizq', 'argent', 'subsistance'],
      'emotions': ['anxious'],
      'topics': ['rizq'],
      'weight': 2,
    },

    // ══════════════════ ÉTUDES / EXAMENS ══════════════════

    '20:114': {
      'surah': 'Ta-Ha', 's': 20, 'a': 114,
      'arabic': 'رَّبِّ زِدْنِي عِلْمًا',
      'fr': 'Mon Seigneur, augmente ma science.',
      'explanation': 'Cette dua de 4 mots a été enseignée par Allah Lui-même au Prophète ﷺ. Courte, directe, profonde. Le savoir vient d\'Allah — Lui demander de l\'augmenter, c\'est s\'aligner avec la bonne source.',
      'reminder': 'Commence chaque session d\'étude par رب زدني علما. Puis travaille. Les deux ensemble.',
      'keywords': ['examen', 'étude', 'bac', 'révision', 'université', 'apprendre', 'mémoire', 'comprend pas', 'exam', 'study', 'imtihan', 'dars'],
      'emotions': ['anxious'],
      'topics': ['study'],
      'weight': 3,
    },

    '96:1': {
      'surah': 'Al-Alaq', 's': 96, 'a': 1,
      'arabic': 'اقْرَأْ بِاسْمِ رَبِّكَ الَّذِي خَلَقَ',
      'fr': 'Lis au nom de ton Seigneur qui a créé.',
      'explanation': 'Le premier mot révélé à l\'humanité était "Lis". L\'Islam a commencé par une invitation à la connaissance. Apprendre est un acte spirituel.',
      'reminder': 'Chaque page que tu révises est un acte d\'adoration si tu as la bonne intention.',
      'keywords': ['lire', 'apprendre', 'étude', 'savoir', 'connaissance', 'read', 'learn', 'dars'],
      'emotions': ['hopeful'],
      'topics': ['study'],
      'weight': 2,
    },

    '58:11': {
      'surah': 'Al-Mujadila', 's': 58, 'a': 11,
      'arabic': 'يَرْفَعِ اللَّهُ الَّذِينَ آمَنُوا مِنكُمْ وَالَّذِينَ أُوتُوا الْعِلْمَ دَرَجَاتٍ',
      'fr': 'Allah élève en degrés ceux d\'entre vous qui croient et ceux à qui le savoir a été accordé.',
      'explanation': 'La connaissance élève. Pas socialement — spirituellement. Chaque chose que tu apprends te rapproche d\'une compréhension plus profonde de la création d\'Allah.',
      'reminder': 'Tu ne travailles pas juste pour un diplôme. Tu travailles pour t\'élever.',
      'keywords': ['diplôme', 'réussite', 'études', 'savoir', 'connaissance', 'niveau', 'élève', 'degree'],
      'emotions': ['hopeful', 'grateful'],
      'topics': ['study'],
      'weight': 2,
    },

    // ══════════════════ FAMILLE ══════════════════

    '17:23': {
      'surah': 'Al-Isra', 's': 17, 'a': 23,
      'arabic': 'وَقَضَىٰ رَبُّكَ أَلَّا تَعْبُدُوا إِلَّا إِيَّاهُ وَبِالْوَالِدَيْنِ إِحْسَانًا',
      'fr': 'Ton Seigneur a décrété que vous n\'adoriez que Lui et que vous soyez bons envers vos parents.',
      'explanation': 'Allah a mis l\'ihsan envers les parents juste après Son adoration — pas après la prière, pas après le jeûne. Juste après. L\'importance qu\'Il leur accorde est immense.',
      'reminder': 'Même si la relation est difficile, essaie. Allah voit chaque effort.',
      'keywords': ['parents', 'mère', 'père', 'mama', 'baba', 'famille', 'family', 'walida', 'walid', 'والدين'],
      'emotions': ['sad', 'angry', 'grateful'],
      'topics': ['family'],
      'weight': 3,
    },

    '31:14': {
      'surah': 'Luqman', 's': 31, 'a': 14,
      'arabic': 'وَوَصَّيْنَا الْإِنسَانَ بِوَالِدَيْهِ حَمَلَتْهُ أُمُّهُ وَهْنًا عَلَىٰ وَهْنٍ',
      'fr': 'Nous avons commandé à l\'homme d\'être bon envers ses parents. Sa mère l\'a porté, dans la faiblesse et l\'épuisement.',
      'explanation': 'Ce verset rappelle le sacrifice invisible de la mère — les nuits sans sommeil, la douleur, l\'épuisement. Avant même que tu pusses te souvenir, elle donnait.',
      'reminder': 'Un appel, un sourire, un "allez bien ?" — ça compte plus que tu ne l\'imagines.',
      'keywords': ['mère', 'mama', 'ommi', 'أم', 'maman', 'mother', 'parents'],
      'emotions': ['grateful', 'sad'],
      'topics': ['family'],
      'weight': 2,
    },

    // ══════════════════ PRIÈRE / FOI ══════════════════

    '29:45': {
      'surah': 'Al-Ankabut', 's': 29, 'a': 45,
      'arabic': 'إِنَّ الصَّلَاةَ تَنْهَىٰ عَنِ الْفَحْشَاءِ وَالْمُنكَرِ ۗ وَلَذِكْرُ اللَّهِ أَكْبَرُ',
      'fr': 'La prière préserve de la turpitude et de l\'acte blâmable. Et le rappel d\'Allah est plus grand encore.',
      'explanation': 'La prière n\'est pas juste une obligation — c\'est une protection. Elle change de l\'intérieur. Pas immédiatement peut-être, mais progressivement, elle éloigne de ce qui te nuit.',
      'reminder': 'Si tu as du mal avec la prière, commence par une seule. Fajr ou Maghrib. Juste une. Et continue.',
      'keywords': ['salat', 'prière', 'prier', 'صلاة', 'namaz', 'prays', 'salah', 'salli', 'صلي'],
      'emotions': ['lost', 'hopeful'],
      'topics': ['prayer'],
      'weight': 3,
    },

    '20:14': {
      'surah': 'Ta-Ha', 's': 20, 'a': 14,
      'arabic': 'وَأَقِمِ الصَّلَاةَ لِذِكْرِي',
      'fr': 'Accomplis la prière pour Me rappeler.',
      'explanation': 'La prière n\'est pas pour Allah — Il n\'en a pas besoin. Elle est pour toi : un rappel 5 fois par jour que tu n\'es pas seul(e), que quelqu\'un t\'entend, que ta vie a un sens.',
      'reminder': 'La prière n\'est pas une corvée. C\'est un rendez-vous avec Celui qui t\'aime le plus.',
      'keywords': ['salat', 'prière', 'oublié de prier', 'arrêté de prier', 'prière difficile', 'reconnect', 'faith'],
      'emotions': ['lost', 'lonely'],
      'topics': ['prayer'],
      'weight': 2,
    },

    '2:45': {
      'surah': 'Al-Baqara', 's': 2, 'a': 45,
      'arabic': 'وَاسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ',
      'fr': 'Cherchez secours dans la patience et la prière.',
      'explanation': 'Face à n\'importe quelle difficulté, la prescription divine est simple : patience + prière. Ces deux choses ensemble sont un ancrage qui tient quand tout le reste lâche.',
      'reminder': 'Fais 2 rak\'at. Rien que ça. Souvent, les choses semblent différentes après.',
      'keywords': ['secours', 'aide', 'aider', 'difficile', 'prière', 'patience', 'sabr', 'salat'],
      'emotions': ['anxious', 'sad'],
      'topics': ['prayer', 'general'],
      'weight': 2,
    },

    // ══════════════════ MARIAGE / RELATION ══════════════════

    '30:21': {
      'surah': 'Ar-Rum', 's': 30, 'a': 21,
      'arabic': 'وَمِنْ آيَاتِهِ أَنْ خَلَقَ لَكُم مِّنْ أَنفُسِكُمْ أَزْوَاجًا لِّتَسْكُنُوا إِلَيْهَا وَجَعَلَ بَيْنَكُم مَّوَدَّةً وَرَحْمَةً',
      'fr': 'Parmi Ses signes : Il a créé pour vous des épouses pour que vous viviez en tranquillité avec elles, et Il a mis entre vous affection et miséricorde.',
      'explanation': 'Le mariage dans le Coran n\'est pas un contrat social — c\'est un signe d\'Allah. Sakina (tranquillité), mawadda (affection), rahma (miséricorde) : ce sont les trois piliers qu\'Il a voulu entre époux.',
      'reminder': 'Si tu cherches quelqu\'un, cherche d\'abord ces qualités. Si tu es marié(e), cultive ces trois choses.',
      'keywords': ['mariage', 'zawaj', 'mari', 'femme', 'époux', 'épouse', 'amour', 'relation', 'couple', 'زواج'],
      'emotions': ['hopeful', 'lonely'],
      'topics': ['marriage'],
      'weight': 3,
    },

    '2:187': {
      'surah': 'Al-Baqara', 's': 2, 'a': 187,
      'arabic': 'هُنَّ لِبَاسٌ لَّكُمْ وَأَنتُمْ لِبَاسٌ لَّهُنَّ',
      'fr': 'Elles sont un vêtement pour vous et vous êtes un vêtement pour elles.',
      'explanation': 'Le vêtement cache les défauts, protège, réchauffe et embellit. Le Coran utilise cette métaphore pour décrire la relation entre époux : une protection mutuelle, une couverture des imperfections de l\'autre.',
      'reminder': 'Un bon mariage commence par protéger les secrets et la dignité de l\'autre.',
      'keywords': ['mariage', 'époux', 'épouse', 'couple', 'relation', 'confiance', 'intimité'],
      'emotions': ['hopeful', 'grateful'],
      'topics': ['marriage'],
      'weight': 2,
    },

    // ══════════════════ SANTÉ ══════════════════

    '26:80': {
      'surah': 'Ash-Shuara', 's': 26, 'a': 80,
      'arabic': 'وَإِذَا مَرِضْتُ فَهُوَ يَشْفِينِ',
      'fr': 'Et quand je suis malade, c\'est Lui qui me guérit.',
      'explanation': 'Ibrahim ﷺ n\'a pas dit "quand Allah me rend malade" — il a dit "quand je suis malade". La maladie peut avoir des causes humaines. Mais la guérison vient d\'Allah. Les médecins soignent — Allah guérit.',
      'reminder': 'Prends tes médicaments ET fais tes duas. Les deux ensembles.',
      'keywords': ['malade', 'maladie', 'santé', 'douleur', 'souffrance', 'guérison', 'sick', 'ill', 'pain', 'شفاء', 'مريض'],
      'emotions': ['sad', 'anxious'],
      'topics': ['health'],
      'weight': 3,
    },

    '10:57': {
      'surah': 'Yunus', 's': 10, 'a': 57,
      'arabic': 'وَشِفَاءٌ لِّمَا فِي الصُّدُورِ',
      'fr': 'Et une guérison pour ce qui est dans les poitrines.',
      'explanation': 'Le Coran guérit ce que les médecins ne peuvent pas atteindre : la douleur intérieure, l\'anxiété, le cœur brisé, la peur. C\'est une guérison spirituelle autant que psychologique.',
      'reminder': 'Lis quelques versets ce soir, même si tu ne comprends pas tout. Laisse les mots agir.',
      'keywords': ['cœur blessé', 'intérieur', 'âme', 'spiritual', 'douleur intérieure', 'guérison', 'heal', 'healing'],
      'emotions': ['sad', 'anxious', 'lonely'],
      'topics': ['health', 'general'],
      'weight': 2,
    },

    // ══════════════════ DEUIL / PERTE ══════════════════

    '2:156': {
      'surah': 'Al-Baqara', 's': 2, 'a': 156,
      'arabic': 'إِنَّا لِلَّهِ وَإِنَّا إِلَيْهِ رَاجِعُونَ',
      'fr': 'Nous appartenons à Allah et c\'est à Lui que nous retournerons.',
      'explanation': 'Cette phrase porte tout un univers de sens. Elle rappelle que rien ne nous appartient vraiment — ni les êtres qu\'on aime, ni la santé, ni le temps. Et dans cette acceptation, il y a une paix profonde.',
      'reminder': 'La perte est douloureuse parce que l\'amour était réel. Cet amour n\'est pas perdu.',
      'keywords': ['décès', 'mort', 'perdu quelqu\'un', 'deuil', 'inna lillahi', 'innalillahi', 'mariage', 'وفاة', 'مات', 'grief', 'loss'],
      'emotions': ['sad'],
      'topics': ['grief'],
      'weight': 3,
    },

    '3:185': {
      'surah': 'Al-Imran', 's': 3, 'a': 185,
      'arabic': 'كُلُّ نَفْسٍ ذَائِقَةُ الْمَوْتِ',
      'fr': 'Tout être vivant goûtera à la mort.',
      'explanation': 'Ce rappel n\'est pas morbide — il est libérateur. La mort est universelle, certaine, et fait partie du plan divin. Savoir cela aide à lâcher prise et à se concentrer sur ce qui compte.',
      'reminder': 'Ceux que tu aimes et qui sont partis t\'attendent. Concentre-toi sur ce retour.',
      'keywords': ['mort', 'décès', 'parti', 'gone', 'disparu', 'deuil', 'loss', 'grief'],
      'emotions': ['sad'],
      'topics': ['grief'],
      'weight': 2,
    },

    // ══════════════════ VERSETS GÉNÉRAUX (force, rappel) ══════════════════

    '2:255': {
      'surah': 'Al-Baqara', 's': 2, 'a': 255,
      'arabic': 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ',
      'fr': 'Allah ! Point de divinité à part Lui, le Vivant, Celui qui subsiste par Lui-même.',
      'explanation': 'L\'Ayat al-Kursi — le verset le plus puissant du Coran selon le Prophète ﷺ. Le lire rappelle qui est réellement aux commandes : pas ton patron, pas tes parents, pas le destin aveugle. Allah.',
      'reminder': 'Lis l\'Ayat al-Kursi avant de dormir. Protection et paix garanties ﷺ.',
      'keywords': ['protection', 'ayat kursi', 'ayatul kursi', 'puissant', 'protège', 'sécurité', 'safety'],
      'emotions': ['anxious', 'lonely'],
      'topics': ['general', 'prayer'],
      'weight': 2,
    },

    '112:1': {
      'surah': 'Al-Ikhlas', 's': 112, 'a': 1,
      'arabic': 'قُلْ هُوَ اللَّهُ أَحَدٌ',
      'fr': 'Dis : Il est Allah, Unique.',
      'explanation': 'Cette sourate vaut un tiers du Coran selon le Prophète ﷺ. En trois versets, elle dit tout ce qu\'il faut savoir sur Allah : Il est Un, Il n\'a besoin de rien et tout a besoin de Lui, Il n\'engendre pas et n\'est pas engendré.',
      'reminder': 'Répète Qul Hu Allahu Ahad trois fois — ça équivaut à réciter tout le Coran.',
      'keywords': ['tawhid', 'unicité', 'ikhlas', 'islam', 'foi', 'croyance', 'dieu', 'allah'],
      'emotions': ['general'],
      'topics': ['prayer', 'general'],
      'weight': 1,
    },

    '9:40': {
      'surah': 'At-Tawba', 's': 9, 'a': 40,
      'arabic': 'إِنَّ اللَّهَ مَعَنَا',
      'fr': 'Assurément, Allah est avec nous.',
      'explanation': 'Le Prophète ﷺ a murmuré ces mots à Abu Bakr dans la caverne, entourés d\'ennemis. Trois mots qui ont suffi à calmer la peur. Ces mêmes mots sont pour toi aujourd\'hui.',
      'reminder': 'Où que tu sois, dans quelle difficulté que ce soit : Allah est avec toi.',
      'keywords': ['alone', 'peur', 'entouré', 'aidé', 'avec moi', 'wa7d', 'avec nous', 'Allah is with'],
      'emotions': ['lonely', 'anxious'],
      'topics': ['general'],
      'weight': 2,
    },

    '1:1': {
      'surah': 'Al-Fatiha', 's': 1, 'a': 1,
      'arabic': 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'fr': 'Au nom d\'Allah, le Tout Miséricordieux, le Très Miséricordieux.',
      'explanation': 'Deux des noms d\'Allah évoquent Sa miséricorde dans le premier verset du Coran. Ce n\'est pas un hasard : Sa miséricorde est la première chose qu\'Il a voulu te communiquer.',
      'reminder': 'Commence chaque chose difficile par Bismillah. C\'est suffisant pour changer l\'énergie.',
      'keywords': ['commencer', 'bismillah', 'début', 'nouveau', 'start', 'begin', 'miséricorde'],
      'emotions': ['hopeful', 'general'],
      'topics': ['general'],
      'weight': 1,
    },
  };

  // ─── Algorithme de sélection intelligente ────────────────────────────────

  VerseResponse? findRelevantVerse({
    required EmotionType emotion,
    required String topic,
    required String language,
    String userMessage = '',
  }) {
    final msgLower = userMessage.toLowerCase();
    String? bestKey;
    int bestScore = -999;

    for (final entry in _verses.entries) {
      final key = entry.key;
      final v = entry.value;

      // Pénalise les versets récents
      if (_recentKeys.contains(key)) continue;

      int score = 0;

      // +3 par mot-clé trouvé dans le message
      final keywords = v['keywords'] as List<String>;
      for (final kw in keywords) {
        if (msgLower.contains(kw)) score += 3;
      }

      // +2 si l'émotion correspond
      final emotions = v['emotions'] as List<String>;
      if (emotions.contains(emotion.name)) score += 2;

      // +1 si le topic correspond
      final topics = v['topics'] as List<String>;
      if (topics.contains(topic)) score += 1;

      // Bonus pour versets spécifiques (weight)
      score += (v['weight'] as int);

      if (score > bestScore) {
        bestScore = score;
        bestKey = key;
      }
    }

    // Fallback si tous récents
    bestKey ??= _fallbackKey(emotion);

    // Mise à jour anti-répétition
    _recentKeys.add(bestKey);
    if (_recentKeys.length > 5) _recentKeys.removeAt(0);

    return _buildResponse(bestKey);
  }

  VerseResponse? _buildResponse(String key) {
    final v = _verses[key];
    if (v == null) return null;

    final surah = v['s'] as int;
    final ayah = v['a'] as int;

    return VerseResponse(
      surah: v['surah'] as String,
      surahNumber: surah,
      verseNumber: ayah,
      arabicText: v['arabic'] as String,
      translationFr: v['fr'] as String,
      translationEn: v['fr'] as String,
      explanation: v['explanation'] as String,
      spiritualReminder: v['reminder'] as String,
      dua: _getDuaForContext(_emotionFromKey(key), _topicFromKey(key)),
      recitationUrl: _recitationUrl(surah, ayah),
    );
  }

  String _fallbackKey(EmotionType emotion) {
    final fallbacks = {
      EmotionType.anxious: '13:28',
      EmotionType.sad: '39:53',
      EmotionType.lost: '6:125',
      EmotionType.grateful: '14:7',
      EmotionType.hopeful: '94:5',
      EmotionType.angry: '3:134',
      EmotionType.lonely: '2:186',
    };
    return fallbacks[emotion] ?? '2:286';
  }

  EmotionType _emotionFromKey(String key) {
    final v = _verses[key];
    if (v == null) return EmotionType.neutral;
    final emotions = v['emotions'] as List<String>;
    if (emotions.isEmpty) return EmotionType.neutral;
    return EmotionType.values.firstWhere(
      (e) => e.name == emotions.first,
      orElse: () => EmotionType.neutral,
    );
  }

  String _topicFromKey(String key) {
    final v = _verses[key];
    if (v == null) return 'general';
    final topics = v['topics'] as List<String>;
    return topics.isNotEmpty ? topics.first : 'general';
  }

  static String _recitationUrl(int surah, int ayah) {
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return 'https://everyayah.com/data/Alafasy_128kbps/$s$a.mp3';
  }

  // ─── Duas ────────────────────────────────────────────────────────────────

  String _getDuaForContext(EmotionType emotion, String topic) {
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
            '"Ô Allah, Seigneur des hommes, écarte la souffrance. Guéris — Tu es le Guérisseur."';
      case 'family':
        return 'رَبِّ اغْفِرْ لِي وَلِوَالِدَيَّ وَارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا\n'
            '"Seigneur, pardonne-moi et pardonne à mes parents. Prends-les en miséricorde."';
      case 'marriage':
        return 'رَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ أَعْيُنٍ\n'
            '"Seigneur, accorde-nous de nos époux et descendants ce qui réjouit nos yeux."';
      case 'grief':
        return 'إِنَّا لِلَّهِ وَإِنَّا إِلَيْهِ رَاجِعُونَ — اللَّهُمَّ آجُرْنِي فِي مُصِيبَتِي\n'
            '"Nous appartenons à Allah. Ô Allah, récompense-moi dans mon épreuve."';
      case 'prayer':
        return 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ\n'
            '"Ô Allah, aide-moi à Te rappeler, à T\'être reconnaissant et à T\'adorer comme il se doit."';
    }

    return switch (emotion) {
      EmotionType.anxious =>
        'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ وَأَعُوذُ بِكَ مِنَ الْعَجْزِ وَالْكَسَلِ\n'
        '"Ô Allah, je cherche refuge en Toi contre l\'inquiétude, la tristesse, l\'impuissance et la paresse."',
      EmotionType.sad =>
        'اللَّهُمَّ رَحْمَتَكَ أَرْجُو فَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ\n'
        '"Ô Allah, c\'est en Ta miséricorde que j\'espère. Ne me laisse pas à moi-même un seul instant."',
      EmotionType.lost =>
        'اللَّهُمَّ اهْدِنِي لِأَحْسَنِ الْأَخْلَاقِ وَالْأَعْمَالِ لَا يَهْدِي لِأَحْسَنِهَا إِلَّا أَنْتَ\n'
        '"Ô Allah, guide-moi vers les meilleures conduites — nul ne guide vers leur meilleur sauf Toi."',
      EmotionType.grateful =>
        'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ\n'
        '"Ô Allah, aide-moi à Te rappeler, à T\'être reconnaissant et à T\'adorer."',
      EmotionType.lonely =>
        'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ أَصْلِحْ لِي شَأْنِي كُلَّهُ\n'
        '"Ô Toi le Vivant, c\'est en Ta miséricorde que je cherche secours. Améliore toutes mes affaires."',
      EmotionType.hopeful =>
        'اللَّهُمَّ لَا سَهْلَ إِلَّا مَا جَعَلْتَهُ سَهْلًا وَأَنْتَ تَجْعَلُ الْحَزْنَ إِذَا شِئْتَ سَهْلًا\n'
        '"Ô Allah, rien n\'est facile sauf ce que Tu rends facile."',
      EmotionType.angry =>
        'اللَّهُمَّ أَذْهِبْ عَنِّي غَيْظِي وَبَارِكْ لِي فِي أَمْرِي\n'
        '"Ô Allah, fais disparaître ma colère et bénis mes affaires."',
      _ =>
        'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ\n'
        '"Ô Allah, je T\'implore de m\'accorder le pardon et le bien-être en ce monde et dans l\'au-delà."',
    };
  }
}
