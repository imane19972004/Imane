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
import '../../../core/l10n/app_strings.dart';
import '../../../core/models/journal_entry.dart';
import '../../../core/services/supabase_service.dart';

class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  List<FavoriteVerse> _favorites = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final allFavs = <FavoriteVerse>[];

    // Charge depuis SharedPreferences (local)
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList('local_favs_json') ?? [];
    for (final s in rawList) {
      try { allFavs.add(FavoriteVerse.fromJson(jsonDecode(s))); } catch (_) {}
    }

    // Charge aussi depuis Supabase si connecté
    final supabase = ref.read(supabaseServiceProvider);
    if (supabase.isAuthenticated) {
      try {
        final supFavs = await supabase.getFavoriteVerses();
        // Ajoute ceux qui ne sont pas déjà locaux
        for (final f in supFavs) {
          if (!allFavs.any((l) => l.id == f.id)) allFavs.add(f);
        }
      } catch (_) {}
    }

    if (mounted) setState(() { _favorites = allFavs; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Consumer(builder: (_, ref, __) {
          final s = AppStrings.of(ref.watch(appLangProvider));
          return Text(s.favTitle, style: AppTypography.titleLarge);
        }),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _favorites.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _favorites.length,
                  itemBuilder: (ctx, i) => _FavoriteCard(
                    verse: _favorites[i],
                    onRemove: () async {
                      // Supprime localement
                      final prefs = await SharedPreferences.getInstance();
                      final raw = prefs.getStringList('local_favs_json') ?? [];
                      final updated = raw.where((s) {
                        try { return jsonDecode(s)['id'] != _favorites[i].id; } catch (_) { return true; }
                      }).toList();
                      await prefs.setStringList('local_favs_json', updated);
                      // Supprime Supabase si connecté
                      final supabase = ref.read(supabaseServiceProvider);
                      if (supabase.isAuthenticated) {
                        try { await supabase.removeFavoriteVerse(_favorites[i].id); } catch (_) {}
                      }
                      _load();
                    },
                  )
                      .animate()
                      .fadeIn(delay: Duration(milliseconds: i * 60))
                      .slideX(begin: 0.1),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🔖', style: TextStyle(fontSize: 64))
              .animate()
              .scale(duration: 600.ms, curve: Curves.elasticOut),
          const SizedBox(height: 24),
          Consumer(builder: (_, ref, __) {
            final s = AppStrings.of(ref.watch(appLangProvider));
            return Column(
              children: [
                Text(s.favEmpty, style: AppTypography.headlineMedium),
                const SizedBox(height: 12),
                Text(
                  s.favEmptyHint,
                  style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary, height: 1.7),
                  textAlign: TextAlign.center,
                ),
              ],
            );
          }),
        ],
      ).animate().fadeIn(),
    );
  }
}

class _FavoriteCard extends ConsumerStatefulWidget {
  final FavoriteVerse verse;
  final VoidCallback onRemove;

  const _FavoriteCard({required this.verse, required this.onRemove});

  @override
  ConsumerState<_FavoriteCard> createState() => _FavoriteCardState();
}

class _FavoriteCardState extends ConsumerState<_FavoriteCard> {
  bool _isPlaying = false;
  html.AudioElement? _audio;

  @override
  void dispose() {
    _audio?.pause();
    _audio = null;
    super.dispose();
  }

  static String _recitationUrl(int surah, int ayah) {
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return 'https://everyayah.com/data/Alafasy_128kbps/$s$a.mp3';
  }

  void _playAudio() {
    if (_isPlaying) {
      _audio?.pause();
      _audio = null;
      setState(() => _isPlaying = false);
      return;
    }

    final url = _recitationUrl(widget.verse.surahNumber, widget.verse.verseNumber);
    _audio?.pause();
    _audio = html.AudioElement(url);
    _audio!.onEnded.listen((_) {
      if (mounted) setState(() => _isPlaying = false);
    });
    _audio!.onError.listen((_) {
      if (mounted) setState(() => _isPlaying = false);
    });
    _audio!.play();
    setState(() => _isPlaying = true);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: AppColors.emerald.withOpacity(0.08),
              child: Row(
                children: [
                  const Text('📖', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.verse.reference,
                      style: AppTypography.labelSmall
                          .copyWith(color: AppColors.emerald),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _isPlaying ? Icons.stop_rounded : Icons.volume_up_outlined,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                    onPressed: _playAudio,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy_outlined, size: 18, color: AppColors.textMuted),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(
                        text: '${widget.verse.arabicText}\n\n${widget.verse.translationFr}\n— ${widget.verse.reference}',
                      ));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Verset copié')),
                      );
                    },
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                    onPressed: widget.onRemove,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Arabic
                  Text(
                    widget.verse.arabicText,
                    style: AppTypography.arabicVerse
                        .copyWith(color: AppColors.textPrimary),
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
