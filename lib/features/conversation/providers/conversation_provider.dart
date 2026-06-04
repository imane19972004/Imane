import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/message.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/services/ai_service.dart';
import '../../../core/services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';

// ─── State ─────────────────────────────────────────────────────────────────

class ConversationState {
  final List<SakeenaMessage> messages;
  final bool isLoading;
  final String? error;
  final String conversationId;
  final EmotionType? currentEmotion;
  final bool isInCrisis;

  const ConversationState({
    this.messages = const [],
    this.isLoading = false,
    this.error,
    required this.conversationId,
    this.currentEmotion,
    this.isInCrisis = false,
  });

  ConversationState copyWith({
    List<SakeenaMessage>? messages,
    bool? isLoading,
    String? error,
    EmotionType? currentEmotion,
    bool? isInCrisis,
  }) {
    return ConversationState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      conversationId: conversationId,
      currentEmotion: currentEmotion ?? this.currentEmotion,
      isInCrisis: isInCrisis ?? this.isInCrisis,
    );
  }
}

// ─── Notifier ──────────────────────────────────────────────────────────────

class ConversationNotifier extends StateNotifier<ConversationState> {
  final AiService _aiService;
  final SupabaseService _supabaseService;
  final String _conversationId;
  final Gender _gender;

  static const _crisisKeywords = [
    'abandonner', 'abandon', 'plus envie', 'en finir', 'mourir',
    'suicide', 'me tuer', 'fin de tout', 'détruite', 'dépassée',
    'walo', 'maafi', 'خلاص', 'nbghich n3ich', 'je veux mourir',
  ];

  ConversationNotifier({
    required AiService aiService,
    required SupabaseService supabaseService,
    required String conversationId,
    Gender gender = Gender.unspecified,
  })  : _aiService = aiService,
        _supabaseService = supabaseService,
        _conversationId = conversationId,
        _gender = gender,
        super(ConversationState(conversationId: conversationId)) {
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final messages = await _supabaseService.getMessages(_conversationId);
      state = state.copyWith(messages: messages);
    } catch (_) {}
  }

  Future<void> sendMessage(String userText, {bool isVoice = false}) async {
    if (userText.trim().isEmpty) return;

    final isCrisis = _detectCrisis(userText);

    // Add user message immediately
    final userMsg = SakeenaMessage(
      conversationId: _conversationId,
      role: MessageRole.user,
      content: userText,
      isVoice: isVoice,
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isLoading: true,
      error: null,
      isInCrisis: isCrisis,
    );

    // Save user message
    try {
      await _supabaseService.saveMessage(userMsg);
    } catch (_) {}

    try {
      final response = await _aiService.processUserMessage(
        userMessage: userText,
        conversationId: _conversationId,
        history: state.messages,
        gender: _gender,
      );

      // Parse AI response
      final (parsedContent, translations) = _parseAiResponse(response.content);

      final assistantMsg = SakeenaMessage(
        conversationId: _conversationId,
        role: MessageRole.assistant,
        content: parsedContent,
        detectedEmotion: response.detectedEmotion,
        originalLanguage: response.detectedLanguage,
        verse: response.verse,
        translations: translations,
      );

      state = state.copyWith(
        messages: [...state.messages, assistantMsg],
        isLoading: false,
        currentEmotion: response.detectedEmotion,
      );

      // Save assistant message
      try {
        await _supabaseService.saveMessage(assistantMsg);
      } catch (_) {}
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Une erreur est survenue. Vérifie ta connexion.',
      );
    }
  }

  (String, Map<String, String>?) _parseAiResponse(String raw) {
    // Nettoie les balises markdown ```json ... ```
    final cleaned = raw
        .replaceAll(RegExp(r'```json\s*'), '')
        .replaceAll(RegExp(r'```\s*'), '')
        .trim();

    try {
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(cleaned);
      if (jsonMatch != null) {
        final json = jsonDecode(jsonMatch.group(0)!);

        // Format Groq : {message, fr, darija, ar, en}
        if (json['message'] != null) {
          final content = (json['message'] as String).trim();
          final translations = <String, String>{};
          for (final lang in ['fr', 'darija', 'ar', 'en']) {
            if (json[lang] != null) {
              translations[lang] = (json[lang] as String).trim();
            }
          }
          return (content, translations.isNotEmpty ? translations : null);
        }

        // Format fallback : {emotional_response, translations}
        if (json['emotional_response'] != null) {
          final content = (json['emotional_response'] as String).trim();
          Map<String, String>? translations;
          if (json['translations'] is Map) {
            translations = Map<String, String>.from(
              (json['translations'] as Map).map((k, v) => MapEntry(k.toString(), v.toString().trim())),
            );
          }
          return (content, translations);
        }
      }
    } catch (_) {}

    // Si le parsing échoue : retourne le texte brut sans JSON
    final withoutJson = cleaned.replaceAll(RegExp(r'\{[\s\S]*\}'), '').trim();
    return (withoutJson.isNotEmpty ? withoutJson : cleaned, null);
  }

  bool _detectCrisis(String text) {
    final lower = text.toLowerCase();
    return _crisisKeywords.any((kw) => lower.contains(kw));
  }

  void clearError() => state = state.copyWith(error: null);

  void resetConversation() {
    state = ConversationState(conversationId: const Uuid().v4());
  }
}

// ─── Providers ─────────────────────────────────────────────────────────────

final conversationIdProvider = StateProvider<String>((ref) => const Uuid().v4());

final conversationProvider =
    StateNotifierProvider<ConversationNotifier, ConversationState>((ref) {
  final conversationId = ref.watch(conversationIdProvider);
  final profile = ref.watch(currentUserProfileProvider);
  return ConversationNotifier(
    aiService: ref.read(aiServiceProvider),
    supabaseService: ref.read(supabaseServiceProvider),
    conversationId: conversationId,
    gender: profile?.gender ?? Gender.unspecified,
  );
});
