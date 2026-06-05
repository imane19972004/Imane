import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── Provider ────────────────────────────────────────────────────────────────

final appLangProvider = StateNotifierProvider<AppLangNotifier, String>((ref) {
  return AppLangNotifier();
});

class AppLangNotifier extends StateNotifier<String> {
  AppLangNotifier() : super('fr') {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getString('setting_lang') ?? 'fr';
  }

  Future<void> setLang(String lang) async {
    state = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('setting_lang', lang);
  }
}

// ─── Extension ───────────────────────────────────────────────────────────────

extension AppStringsExt on WidgetRef {
  AppStrings get s => AppStrings.of(read(appLangProvider));
}

extension AppStringsContext on BuildContext {
  // Usage: context.s(ref).chat
  AppStrings s(WidgetRef ref) => AppStrings.of(ref.watch(appLangProvider));
}

// ─── Traductions ─────────────────────────────────────────────────────────────

class AppStrings {
  final String lang;
  const AppStrings._(this.lang);

  static AppStrings of(String lang) => AppStrings._(lang);

  bool get isArabic => lang == 'ar';
  TextDirection get dir => isArabic ? TextDirection.rtl : TextDirection.ltr;

  // Navigation
  String get chat        => _t('Chat', 'المحادثة', 'Chat');
  String get favorites   => _t('Mes Versets', 'آياتي', 'My Verses');
  String get journal     => _t('Journal', 'يومياتي', 'Journal');
  String get settings    => _t('Paramètres', 'الإعدادات', 'Settings');

  // Chat screen
  String get chatHint    => _t('Parle-moi en darija, arabe, français...', 'كلّمني بالعربية، الدارجة، الفرنسية...', 'Talk to me in any language...');
  String get listening   => _t('J\'écoute...', 'أسمعك...', 'Listening...');
  String get voiceMsg    => _t('Message vocal', 'رسالة صوتية', 'Voice message');
  String get typing      => _t('Imane écrit...', 'إيمان تكتب...', 'Imane is typing...');

  // Favorites
  String get favTitle       => _t('Mes Versets', 'آياتي المفضّلة', 'My Verses');
  String get favSubtitle    => _t('آياتي المفضّلة', 'My saved verses', 'آياتي المفضّلة');
  String get favEmpty       => _t('Aucun verset sauvegardé', 'لا توجد آيات محفوظة', 'No saved verses');
  String get favEmptyHint   => _t('Appuie sur 🔖 dans une conversation\npour sauvegarder un verset.', 'اضغط على 🔖 في المحادثة لحفظ آية.', 'Tap 🔖 in a conversation\nto save a verse.');
  String get verseCopied    => _t('Verset copié', 'تم نسخ الآية', 'Verse copied');

  // Journal
  String get journalTitle   => _t('Journal Spirituel', 'تأمّل يومي', 'Spiritual Journal');
  String get journalSub     => _t('تأمّل يومي', 'Daily reflection', 'تأمّل يومي');
  String get journalEmpty   => _t('Commence ton journal spirituel', 'ابدأ يومياتك الروحية', 'Start your spiritual journal');
  String get journalToday   => _t('Aujourd\'hui', 'اليوم', 'Today');
  String get journalSave    => _t('Enregistrer', 'حفظ', 'Save');
  String get journalReflect => _t('Ta réflexion du jour...', 'تأملاتك اليوم...', 'Your thoughts today...');
  String get journalGrat    => _t('Ce pour quoi je suis reconnaissant(e)...', 'أنا ممتنّ/ة لـ...', 'I\'m grateful for...');

  // Settings
  String get settingsLang      => _t('Langue', 'اللغة', 'Language');
  String get settingsAppLang   => _t('Langue de l\'app', 'لغة التطبيق', 'App language');
  String get settingsConvLang  => _t('Langue de conversation', 'لغة المحادثة', 'Conversation language');
  String get settingsNotifs    => _t('Notifications', 'الإشعارات', 'Notifications');
  String get settingsDailyR    => _t('Rappels quotidiens', 'تذكيرات يومية', 'Daily reminders');
  String get settingsDailyV    => _t('Verset du jour', 'آية اليوم', 'Verse of the day');
  String get settingsAccount   => _t('Compte', 'الحساب', 'Account');
  String get settingsPrivacy   => _t('Confidentialité', 'الخصوصية', 'Privacy');
  String get settingsAbout     => _t('À propos de Imane', 'حول إيمان', 'About Imane');
  String get settingsSignOut   => _t('Se déconnecter', 'تسجيل الخروج', 'Sign out');
  String get signOutConfirm    => _t('Es-tu sûr(e) de vouloir te déconnecter ?', 'هل أنت متأكد من تسجيل الخروج؟', 'Are you sure you want to sign out?');
  String get cancel            => _t('Annuler', 'إلغاء', 'Cancel');
  String get confirm           => _t('Déconnecter', 'خروج', 'Sign out');

  // Language names
  String get langFr     => _t('Français', 'الفرنسية', 'French');
  String get langAr     => _t('العربية', 'العربية', 'Arabic');
  String get langEn     => _t('English', 'الإنجليزية', 'English');
  String get langDarija => _t('Darija (المغربية)', 'الدارجة المغربية', 'Darija (Moroccan)');
  String get langAuto   => _t('Automatique', 'تلقائي', 'Automatic');

  String _t(String fr, String ar, String en) {
    if (lang == 'ar') return ar;
    if (lang == 'en') return en;
    return fr;
  }
}
