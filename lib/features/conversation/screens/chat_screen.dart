import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/models/message.dart';
import '../../../core/services/voice_service.dart';
import '../providers/conversation_provider.dart';
import '../widgets/message_bubble.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();
  bool _isListening = false;
  bool _voiceSent = false;
  String _voiceLocale = 'fr-FR';

  static const _locales = ['fr-FR', 'ar-MA', 'en-US'];
  static const _localeFlags = {'fr-FR': '🇫🇷', 'ar-MA': '🇲🇦', 'en-US': '🇺🇸'};

  void _cycleLocale() {
    if (_isListening) return;
    final idx = _locales.indexOf(_voiceLocale);
    setState(() => _voiceLocale = _locales[(idx + 1) % _locales.length]);
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        if (animated) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: 400.ms,
            curve: Curves.easeOut,
          );
        } else {
          _scrollController.jumpTo(
            _scrollController.position.maxScrollExtent,
          );
        }
      }
    });
  }

  Future<void> _sendMessage({bool isVoice = false}) async {
    // Bloque si déjà en train de répondre
    if (ref.read(conversationProvider).isLoading) return;
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    _textController.clear();
    _focusNode.unfocus();

    await ref.read(conversationProvider.notifier).sendMessage(
          text,
          isVoice: isVoice,
        );

    _scrollToBottom();
  }

  Future<void> _startVoiceInput() async {
    final voice = ref.read(voiceServiceProvider);
    _voiceSent = false;
    setState(() => _isListening = true);
    await voice.startListening(
      localeId: _voiceLocale,
      onResult: (text) {
        if (mounted && text.isNotEmpty) {
          setState(() => _textController.text = text);
        }
      },
      onDone: () {
        if (!mounted || _voiceSent) return;
        _voiceSent = true;
        final text = _textController.text.trim();
        setState(() => _isListening = false);
        if (text.isNotEmpty && !ref.read(conversationProvider).isLoading) {
          _sendMessage(isVoice: true);
        }
      },
    );
  }

  Future<void> _stopVoiceInput() async {
    final voice = ref.read(voiceServiceProvider);
    setState(() => _isListening = false);
    // Arrête le micro seulement — l'envoi se fait uniquement via _startVoiceInput
    await voice.stopListening(
      onResult: (_) {},
      onDone: () {
        if (mounted && !_voiceSent && _textController.text.isNotEmpty) {
          _voiceSent = true;
          _sendMessage(isVoice: true);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final conversationState = ref.watch(conversationProvider);

    // Auto scroll sur nouveaux messages et streaming
    ref.listen(conversationProvider, (prev, next) {
      if (prev?.messages.length != next.messages.length ||
          (next.streamingText.isNotEmpty && prev?.streamingText != next.streamingText)) {
        _scrollToBottom();
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(conversationState),
      body: Column(
        children: [
          // Crisis banner
          if (conversationState.isInCrisis) _CrisisBanner(),

          // Messages
          Expanded(
            child: conversationState.messages.isEmpty && conversationState.streamingText.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    itemCount: conversationState.messages.length +
                        (conversationState.isLoading ? 1 : 0),
                    itemBuilder: (ctx, i) {
                      if (i == conversationState.messages.length) {
                        // Streaming en cours — affiche le texte en temps réel
                        if (conversationState.streamingText.isNotEmpty) {
                          return _buildStreamingBubble(conversationState.streamingText);
                        }
                        return _buildTypingIndicator();
                      }
                      return MessageBubble(
                        message: conversationState.messages[i],
                        isLast: i == conversationState.messages.length - 1,
                      );
                    },
                  ),
          ),

          // Input
          _buildInputBar(conversationState.isLoading),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(ConversationState state) {
    return AppBar(
      title: Column(
        children: [
          Text(
            'إيمان',
            style: AppTypography.arabicMedium.copyWith(
              color: AppColors.primary,
              fontSize: 20,
            ),
            textDirection: TextDirection.rtl,
          ),
          if (state.currentEmotion != null && state.currentEmotion != EmotionType.neutral)
            Text(
              _emotionLabel(state.currentEmotion!),
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textMuted,
                fontSize: 10,
              ),
            ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.add_comment_outlined),
          onPressed: () {
            ref.read(conversationProvider.notifier).resetConversation();
          },
          tooltip: 'Nouvelle conversation',
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 40),

          // Bismillah
          Text(
            'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ',
            style: AppTypography.arabicVerse.copyWith(
              color: AppColors.primary,
              fontSize: 28,
            ),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
          ).animate().fadeIn(duration: 800.ms),

          const SizedBox(height: 32),

          Text(
            'Comment puis-je t\'aider aujourd\'hui ?',
            style: AppTypography.headlineMedium.copyWith(
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 300.ms),

          const SizedBox(height: 12),

          Text(
            'Parle-moi en français, arabe, anglais ou darija.\nJe suis là pour t\'écouter et t\'accompagner.',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              height: 1.7,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 500.ms),

          const SizedBox(height: 40),

          // Suggestion chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _SuggestionChip(
                text: 'Je me sens anxieux/se...',
                onTap: () => _textController.text = 'Je me sens anxieux/se et j\'ai peur de l\'avenir',
              ),
              _SuggestionChip(
                text: 'قلبي مخنوق',
                isArabic: true,
                onTap: () => _textController.text = 'قلبي مخنوق وما عرفتش كيفاش نتصرف',
              ),
              _SuggestionChip(
                text: 'J\'ai du mal à prier...',
                onTap: () => _textController.text = 'J\'ai du mal à maintenir mes prières, je me sens loin d\'Allah',
              ),
              _SuggestionChip(
                text: 'Alhamdulillah pour...',
                onTap: () => _textController.text = 'Alhamdulillah, je veux partager ma gratitude',
              ),
              _SuggestionChip(
                text: 'Je stresse pour mes examens',
                onTap: () => _textController.text = 'Je stresse énormément pour mes examens, aide-moi',
              ),
            ],
          ).animate().fadeIn(delay: 700.ms),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.spiritualGradient,
            ),
            child: const Center(
              child: Text(
                'س',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 16,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomRight: Radius.circular(20),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                3,
                (i) => Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: const BoxDecoration(
                    color: AppColors.textMuted,
                    shape: BoxShape.circle,
                  ),
                )
                    .animate(onPlay: (c) => c.repeat())
                    .scale(
                      begin: const Offset(1, 1),
                      end: const Offset(1.4, 1.4),
                      duration: 600.ms,
                      delay: Duration(milliseconds: i * 200),
                      curve: Curves.easeInOut,
                    )
                    .then()
                    .scale(
                      begin: const Offset(1.4, 1.4),
                      end: const Offset(1, 1),
                      duration: 600.ms,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreamingBubble(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 32, height: 32,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.spiritualGradient,
            ),
            child: const Center(
              child: Text('إ', style: TextStyle(fontFamily: 'Amiri', fontSize: 16, color: Colors.white)),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                  bottomLeft: Radius.circular(4),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      text,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 2, height: 16,
                    color: AppColors.primary,
                  ).animate(onPlay: (c) => c.repeat()).fadeIn(duration: 500.ms).then().fadeOut(duration: 500.ms),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar(bool isLoading) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        top: 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          // Voice button
          GestureDetector(
            onTap: _isListening ? _stopVoiceInput : _startVoiceInput,
            child: AnimatedContainer(
              duration: 300.ms,
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isListening
                    ? AppColors.error.withOpacity(0.1)
                    : AppColors.card,
                border: Border.all(
                  color: _isListening ? AppColors.error : AppColors.border,
                ),
              ),
              child: Icon(
                _isListening ? Icons.stop_rounded : Icons.mic_outlined,
                color: _isListening ? AppColors.error : AppColors.textMuted,
                size: 20,
              ),
            ),
          )
              .animate(target: _isListening ? 1 : 0)
              .scale(end: const Offset(1.1, 1.1), duration: 300.ms),

          const SizedBox(width: 6),

          // Language toggle
          GestureDetector(
            onTap: _cycleLocale,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                _localeFlags[_voiceLocale] ?? '🇫🇷',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),

          const SizedBox(width: 6),

          // Text input
          Expanded(
            child: TextField(
              controller: _textController,
              focusNode: _focusNode,
              maxLines: 4,
              minLines: 1,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: _isListening
                    ? 'J\'écoute...'
                    : 'Parle-moi en darija, arabe, français...',
                hintStyle: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textMuted,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide:
                      const BorderSide(color: AppColors.primary, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                filled: true,
                fillColor: AppColors.card,
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),

          const SizedBox(width: 12),

          // Send button
          GestureDetector(
            onTap: isLoading ? null : () => _sendMessage(),
            child: AnimatedContainer(
              duration: 300.ms,
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isLoading ? null : AppColors.primaryGradient,
                color: isLoading ? AppColors.divider : null,
              ),
              child: Icon(
                Icons.arrow_upward_rounded,
                color: isLoading ? AppColors.textMuted : Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _emotionLabel(EmotionType emotion) {
    return switch (emotion) {
      EmotionType.anxious => 'Je sens ton inquiétude...',
      EmotionType.sad => 'Je suis là pour toi...',
      EmotionType.grateful => 'Alhamdulillah...',
      EmotionType.hopeful => 'Avec l\'espoir...',
      EmotionType.lost => 'Cherchons ensemble...',
      EmotionType.angry => 'Prends un souffle...',
      EmotionType.lonely => 'Tu n\'es pas seul(e)...',
      _ => '',
    };
  }
}

// ─── Sub-widgets ────────────────────────────────────────────────────────────

class _SuggestionChip extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool isArabic;

  const _SuggestionChip({
    required this.text,
    required this.onTap,
    this.isArabic = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          text,
          style: isArabic
              ? AppTypography.arabicSmall.copyWith(
                  color: AppColors.textSecondary,
                )
              : AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
          textDirection: isArabic ? TextDirection.rtl : null,
        ),
      ),
    );
  }
}

class _CrisisBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sorrowful.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.sorrowful.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('💜', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Text(
                'Je suis là pour toi',
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.sorrowful,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Si tu traverses une crise difficile, n\'hésite pas à contacter quelqu\'un de confiance ou une ligne d\'aide professionnelle.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: -0.3);
  }
}
