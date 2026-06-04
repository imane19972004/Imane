// ignore: avoid_web_libraries_in_flutter
import 'dart:convert';
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../core/config.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/models/message.dart';
import 'verse_card.dart';

class MessageBubble extends StatefulWidget {
  final SakeenaMessage message;
  final bool isLast;

  const MessageBubble({
    super.key,
    required this.message,
    this.isLast = false,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  String? _displayLang;
  bool _isTranslating = false;
  final Map<String, String> _cachedTranslations = {};

  static const _langs = ['fr', 'darija', 'ar', 'en'];
  static const _flags = {'fr': '🇫🇷', 'darija': '🇲🇦', 'ar': '🇸🇦', 'en': '🇬🇧'};

  String get _displayText {
    if (_displayLang == null) return widget.message.content;
    return widget.message.translations?[_displayLang!]
        ?? _cachedTranslations[_displayLang!]
        ?? widget.message.content;
  }

  Future<void> _cycleTranslation() async {
    final originalLang = widget.message.originalLanguage ?? 'fr';
    final available = _langs.where((l) => l != originalLang).toList();

    final currentIdx = _displayLang == null ? -1 : available.indexOf(_displayLang!);
    if (currentIdx == available.length - 1) {
      setState(() => _displayLang = null);
      return;
    }

    final next = available[(currentIdx + 1) % available.length];

    // Déjà en cache ou dans translations existantes
    if ((widget.message.translations?[next] != null) || _cachedTranslations.containsKey(next)) {
      setState(() => _displayLang = next);
      return;
    }

    // Traduction via Groq
    setState(() { _isTranslating = true; _displayLang = next; });
    try {
      final translated = await _translateWithGroq(widget.message.content, next);
      _cachedTranslations[next] = translated;
    } catch (_) {}
    if (mounted) setState(() => _isTranslating = false);
  }

  Future<String> _translateWithGroq(String text, String targetLang) async {
    const apiKey = AppConfig.groqApiKey;
    const url = 'https://api.groq.com/openai/v1/chat/completions';
    final langName = {'fr': 'français', 'darija': 'darija marocaine (alphabet arabe)', 'ar': 'arabe (فصحى)', 'en': 'English'}[targetLang] ?? targetLang;

    final body = jsonEncode({
      'model': 'llama-3.3-70b-versatile',
      'messages': [
        {'role': 'system', 'content': 'Tu es un traducteur. Traduis le texte suivant en $langName. Réponds UNIQUEMENT avec la traduction, rien d\'autre.'},
        {'role': 'user', 'content': text},
      ],
      'max_tokens': 512,
    });

    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $apiKey'},
      body: body,
    );
    final data = jsonDecode(response.body);
    return data['choices'][0]['message']['content'] as String? ?? text;
  }

  @override
  Widget build(BuildContext context) {
    final isUser = widget.message.role == MessageRole.user;

    final msg = widget.message;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
                isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isUser) ...[
                Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.spiritualGradient,
                  ),
                  child: const Center(
                    child: Text(
                      'إ',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],

              Flexible(
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.78,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.primary : AppColors.card,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: Radius.circular(isUser ? 20 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (msg.isVoice) ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.mic, size: 12,
                                color: isUser ? Colors.white.withOpacity(0.7) : AppColors.textMuted),
                            const SizedBox(width: 4),
                            Text('Message vocal',
                                style: AppTypography.labelSmall.copyWith(
                                  color: isUser ? Colors.white.withOpacity(0.7) : AppColors.textMuted,
                                )),
                          ],
                        ),
                        const SizedBox(height: 4),
                      ],

                      SelectableText(
                        _displayText,
                        style: AppTypography.bodyMedium.copyWith(
                          color: isUser ? Colors.white : AppColors.textPrimary,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Timestamp + TTS + translation toggle
          Padding(
            padding: EdgeInsets.only(
              top: 4,
              left: isUser ? 0 : 40,
              right: isUser ? 4 : 0,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(msg.createdAt),
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 10,
                  ),
                ),
                if (!isUser && _supportsVoice(msg.originalLanguage)) ...[
                  const SizedBox(width: 8),
                  _SpeakButton(
                    text: _displayText,
                    language: _displayLang ?? msg.originalLanguage ?? 'fr',
                  ),
                ],
                // Bouton traduction (toujours visible sur les messages IA)
                if (!isUser) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _isTranslating ? null : _cycleTranslation,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _displayLang != null ? AppColors.primarySurface : AppColors.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _displayLang != null ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: _isTranslating
                          ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.5))
                          : Text(
                              _flags[_displayLang ?? msg.originalLanguage] ?? '🌐',
                              style: const TextStyle(fontSize: 12),
                            ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (!isUser && msg.verse != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(width: 40),
                  Expanded(child: VerseCard(verse: msg.verse!)),
                ],
              ),
            ),

          if (!isUser && msg.detectedEmotion != null)
            Padding(
              padding: const EdgeInsets.only(left: 40, top: 4),
              child: _EmotionChip(emotion: msg.detectedEmotion!),
            ),
        ],
      ),
    )
        .animate()
        .slideY(
          begin: 0.15,
          duration: 400.ms,
          curve: Curves.easeOut,
        )
        .fadeIn(duration: 300.ms);
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static bool _supportsVoice(String? lang) => true;
}

class _SpeakButton extends StatefulWidget {
  final String text;
  final String language;

  const _SpeakButton({required this.text, required this.language});

  @override
  State<_SpeakButton> createState() => _SpeakButtonState();
}

class _SpeakButtonState extends State<_SpeakButton> {
  bool _isSpeaking = false;

  @override
  void dispose() {
    if (_isSpeaking) html.window.speechSynthesis?.cancel();
    super.dispose();
  }

  void _toggle() {
    final synth = html.window.speechSynthesis;
    if (synth == null) return;

    if (_isSpeaking) {
      synth.cancel();
      setState(() => _isSpeaking = false);
      return;
    }

    synth.cancel();
    _doSpeak(synth);
  }

  // Remove Arabic script characters — French TTS voice can't pronounce them
  // and triggers a SpeechSynthesisErrorEvent. Quranic audio is in the verse card.
  static String _cleanForTts(String text) {
    // Removes Arabic script so French TTS voice doesn't error on it.
    // Uses codeUnitAt to build the regex pattern safely without Unicode literals.
    final arabicChars = RegExp(
      '[؀-ۿݐ-ݿﭐ-﷿ﹰ-﻿]+',
    );
    return text
        .replaceAll(arabicChars, '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
  }

  void _doSpeak(html.SpeechSynthesis synth) {
    final cleaned = _cleanForTts(widget.text);
    if (cleaned.isEmpty) return;

    final isEnglish = widget.language == 'en';
    final targetPrefix = isEnglish ? 'en' : 'fr';
    final fallbackLang = isEnglish ? 'en-US' : 'fr-FR';

    // Explicit voice selection — without this Chrome may use its default (English) voice
    final voices = synth.getVoices();
    html.SpeechSynthesisVoice? pick;

    for (final v in voices) {
      if ((v.lang ?? '').startsWith(targetPrefix) && (v.name ?? '').contains('Google')) {
        pick = v;
        break;
      }
    }
    if (pick == null) {
      for (final v in voices) {
        if ((v.lang ?? '').startsWith(targetPrefix)) {
          pick = v;
          break;
        }
      }
    }

    final utterance = html.SpeechSynthesisUtterance(cleaned);
    utterance.lang = pick?.lang ?? fallbackLang;
    if (pick != null) utterance.voice = pick;
    utterance.rate = 0.85;
    utterance.volume = 1.0;

    utterance.onEnd.listen((_) {
      if (mounted) setState(() => _isSpeaking = false);
    });
    utterance.onError.listen((event) {
      debugPrint('❌ TTS error: $event');
      if (mounted) setState(() => _isSpeaking = false);
    });

    synth.speak(utterance);
    if (mounted) setState(() => _isSpeaking = true);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggle,
      child: Icon(
        _isSpeaking ? Icons.stop_circle_outlined : Icons.volume_up_outlined,
        size: 14,
        color: _isSpeaking ? AppColors.primary : AppColors.textMuted,
      ),
    );
  }
}

class _EmotionChip extends StatelessWidget {
  final EmotionType emotion;

  const _EmotionChip({required this.emotion});

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = _emotionData(emotion);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: color,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  (String, Color, String) _emotionData(EmotionType emotion) {
    return switch (emotion) {
      EmotionType.anxious => ('Anxiété', AppColors.anxious, '🌊'),
      EmotionType.sad => ('Tristesse', AppColors.sorrowful, '💜'),
      EmotionType.grateful => ('Gratitude', AppColors.grateful, '✨'),
      EmotionType.hopeful => ('Espoir', AppColors.hopeful, '🌱'),
      EmotionType.lost => ('Égarement', AppColors.sorrowful, '🧭'),
      EmotionType.angry => ('Colère', AppColors.anxious, '🔥'),
      EmotionType.lonely => ('Solitude', AppColors.calm, '🌙'),
      EmotionType.calm => ('Paix', AppColors.calm, '☁️'),
      EmotionType.neutral => ('', AppColors.textMuted, ''),
    };
  }
}
