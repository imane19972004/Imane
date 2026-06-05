import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Langue de conversation préférée (fr/darija/ar/en)
// '' = auto-détection (défaut)
final conversationLangProvider = StateNotifierProvider<ConversationLangNotifier, String>((ref) {
  return ConversationLangNotifier();
});

class ConversationLangNotifier extends StateNotifier<String> {
  ConversationLangNotifier() : super('') {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getString('setting_conv_lang') ?? '';
  }

  Future<void> setLanguage(String lang) async {
    state = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('setting_conv_lang', lang);
  }
}
