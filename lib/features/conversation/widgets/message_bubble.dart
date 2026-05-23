import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/models/message.dart';
import 'verse_card.dart';

class MessageBubble extends StatelessWidget {
  final SakeenaMessage message;
  final bool isLast;

  const MessageBubble({
    super.key,
    required this.message,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == MessageRole.user;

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
                // Avatar Sakeena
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

              // Bubble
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
                      // Voice indicator
                      if (message.isVoice) ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.mic,
                              size: 12,
                              color: isUser
                                  ? Colors.white.withOpacity(0.7)
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Message vocal',
                              style: AppTypography.labelSmall.copyWith(
                                color: isUser
                                    ? Colors.white.withOpacity(0.7)
                                    : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                      ],

                      // Message text
                      SelectableText(
                        message.content,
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

          // Verse card (assistant messages only)
          if (!isUser && message.verse != null)
            SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.only(left: 40, top: 4),
                child: VerseCard(verse: message.verse!),
              ),
            ),

          // Emotion indicator (assistant messages)
          if (!isUser && message.detectedEmotion != null)
            Padding(
              padding: const EdgeInsets.only(left: 40, top: 4),
              child: _EmotionChip(emotion: message.detectedEmotion!),
            ),

          // Timestamp
          Padding(
            padding: EdgeInsets.only(
              top: 4,
              left: isUser ? 0 : 40,
              right: isUser ? 4 : 0,
            ),
            child: Text(
              _formatTime(message.createdAt),
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textMuted,
                fontSize: 10,
              ),
            ),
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
