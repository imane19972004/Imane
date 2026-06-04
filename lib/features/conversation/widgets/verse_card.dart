// ignore: avoid_web_libraries_in_flutter
import 'dart:convert';
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/models/message.dart';
import '../../../core/models/journal_entry.dart';
import '../../../core/services/supabase_service.dart';

class VerseCard extends ConsumerStatefulWidget {
  final VerseResponse verse;
  final bool showDua;

  const VerseCard({
    super.key,
    required this.verse,
    this.showDua = true,
  });

  @override
  ConsumerState<VerseCard> createState() => _VerseCardState();
}

class _VerseCardState extends ConsumerState<VerseCard> {
  bool _expanded = false;
  bool _isSaved = false;
  bool _isPlaying = false;
  html.AudioElement? _audio;

  @override
  void initState() {
    super.initState();
    _checkIfSaved();
  }

  @override
  void dispose() {
    _audio?.pause();
    _audio = null;
    super.dispose();
  }

  String get _verseKey => '${widget.verse.surahNumber}:${widget.verse.verseNumber}';

  Future<void> _checkIfSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList('local_favs_json') ?? [];
    final savedLocally = rawList.any((s) {
      try { return jsonDecode(s)['id'] == _verseKey; } catch (_) { return false; }
    });
    if (savedLocally) {
      if (mounted) setState(() => _isSaved = true);
      return;
    }
    final supabase = ref.read(supabaseServiceProvider);
    if (!supabase.isAuthenticated) return;
    final saved = await supabase.isVerseFavorited(widget.verse.surahNumber, widget.verse.verseNumber);
    if (mounted) setState(() => _isSaved = saved);
  }

  Future<void> _toggleSave() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList('local_favs_json') ?? [];

    if (_isSaved) {
      // Supprime par id
      final updated = rawList.where((s) {
        try { return jsonDecode(s)['id'] != _verseKey; } catch (_) { return true; }
      }).toList();
      await prefs.setStringList('local_favs_json', updated);
      setState(() => _isSaved = false);
    } else {
      // Sauvegarde le JSON complet localement
      final fav = FavoriteVerse(
        id: _verseKey,
        userId: 'local',
        arabicText: widget.verse.arabicText,
        translationFr: widget.verse.translationFr,
        surah: widget.verse.surah,
        surahNumber: widget.verse.surahNumber,
        verseNumber: widget.verse.verseNumber,
        savedAt: DateTime.now(),
      );
      rawList.add(jsonEncode(fav.toJson()));
      await prefs.setStringList('local_favs_json', rawList);
      setState(() => _isSaved = true);

      // Sync Supabase si connecté
      final supabase = ref.read(supabaseServiceProvider);
      if (supabase.isAuthenticated) {
        try {
          await supabase.addFavoriteVerse(
            FavoriteVerse(
              id: _verseKey,
              userId: supabase.currentUser!.id,
              arabicText: fav.arabicText,
              translationFr: fav.translationFr,
              surah: fav.surah,
              surahNumber: fav.surahNumber,
              verseNumber: fav.verseNumber,
              savedAt: fav.savedAt,
            ),
          );
        } catch (_) {}
      }
    }
  }

  void _playAudio() {
    final url = widget.verse.recitationUrl;
    if (url == null) return;

    if (_isPlaying) {
      _audio?.pause();
      _audio = null;
      setState(() => _isPlaying = false);
      return;
    }

    debugPrint('🎵 Playing: $url  [${widget.verse.surahNumber}:${widget.verse.verseNumber}]');

    _audio?.pause();
    _audio = html.AudioElement()
      ..src = url
      ..load();
    _audio!.onEnded.listen((_) {
      if (mounted) setState(() => _isPlaying = false);
    });
    _audio!.onError.listen((_) {
      debugPrint('❌ Audio error code=${_audio?.error?.code} msg=${_audio?.error?.message}');
      if (mounted) setState(() => _isPlaying = false);
    });
    _audio!.play();
    setState(() => _isPlaying = true);
  }

  void _copyVerse() {
    final text =
        '${widget.verse.arabicText}\n\n${widget.verse.translationFr}\n— ${widget.verse.reference}';
    Clipboard.setData(ClipboardData(text: text));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.emerald.withOpacity(0.08),
            AppColors.primaryLight.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.emerald.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: AppColors.emerald.withOpacity(0.1),
              child: Row(
                children: [
                  const Text(
                    '📖',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.verse.reference,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.emerald,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  // Action icons
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ActionIcon(
                        icon: _isPlaying ? Icons.stop_rounded : Icons.volume_up_outlined,
                        onTap: _playAudio,
                      ),
                      _ActionIcon(
                        icon: _isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline,
                        color: _isSaved ? AppColors.primary : null,
                        onTap: _toggleSave,
                      ),
                      _ActionIcon(
                        icon: Icons.copy_outlined,
                        onTap: _copyVerse,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Arabic text
                  Text(
                    widget.verse.arabicText,
                    style: AppTypography.arabicVerse.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(color: AppColors.divider),
                  ),

                  // Translation
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.verse.translationFr,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic,
                        height: 1.7,
                      ),
                    ),
                  ),

                  // Expandable section
                  if (widget.showDua) ...[
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () => setState(() => _expanded = !_expanded),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Text(
                            _expanded ? 'Masquer la doua' : 'Voir la doua',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _expanded
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),

                    if (_expanded)
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primarySurface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.verse.dua,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.primaryDark,
                            height: 2.0,
                          ),
                        ),
                      ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.1),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final VoidCallback onTap;

  const _ActionIcon({
    required this.icon,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Icon(
          icon,
          size: 14,
          color: color ?? AppColors.textMuted,
        ),
      ),
    );
  }
}
