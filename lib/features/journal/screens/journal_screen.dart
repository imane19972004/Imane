import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/models/journal_entry.dart';
import '../../../core/models/message.dart';
import '../../../core/services/supabase_service.dart';

class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  List<JournalEntry> _entries = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    final all = <JournalEntry>[];

    // Local
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('local_journal') ?? [];
    for (final s in raw) {
      try { all.add(JournalEntry.fromJson(jsonDecode(s))); } catch (_) {}
    }

    // Supabase si connecté
    final supabase = ref.read(supabaseServiceProvider);
    if (supabase.isAuthenticated) {
      try {
        final sup = await supabase.getJournalEntries();
        for (final e in sup) {
          if (!all.any((l) => l.id == e.id)) all.add(e);
        }
      } catch (_) {}
    }

    all.sort((a, b) => b.date.compareTo(a.date));
    if (mounted) setState(() { _entries = all; _isLoading = false; });
  }

  void _openAddEntry() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddEntrySheet(onSave: (entry) async {
        // Sauvegarde locale
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getStringList('local_journal') ?? [];
        raw.add(jsonEncode(entry.toJson()));
        await prefs.setStringList('local_journal', raw);
        // Supabase si connecté
        final supabase = ref.read(supabaseServiceProvider);
        if (supabase.isAuthenticated) {
          try { await supabase.saveJournalEntry(entry); } catch (_) {}
        }
        _loadEntries();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              'Journal Spirituel',
              style: AppTypography.titleLarge,
            ),
            Text(
              'تأمّل يومي',
              style: AppTypography.arabicSmall.copyWith(
                color: AppColors.textMuted,
              ),
              textDirection: TextDirection.rtl,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddEntry,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.edit_outlined, color: Colors.white),
        label: Text(
          'Aujourd\'hui',
          style: AppTypography.labelLarge.copyWith(color: Colors.white),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _entries.isEmpty
              ? _buildEmptyState()
              : _buildList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📝', style: TextStyle(fontSize: 64))
              .animate()
              .scale(duration: 600.ms, curve: Curves.elasticOut),
          const SizedBox(height: 24),
          Text(
            'Commence ton journal spirituel',
            style: AppTypography.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'Note chaque jour ton humeur, tes réflexions\net les versets qui t\'ont touché.',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              height: 1.7,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ).animate().fadeIn(),
    );
  }

  Widget _buildList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _entries.length,
      itemBuilder: (ctx, i) {
        final entry = _entries[i];
        return _JournalCard(entry: entry)
            .animate()
            .fadeIn(delay: Duration(milliseconds: i * 80))
            .slideX(begin: -0.1);
      },
    );
  }
}

class _JournalCard extends StatelessWidget {
  final JournalEntry entry;

  const _JournalCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final (emoji, color) = _moodData(entry.mood);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatDate(entry.date),
                      style: AppTypography.titleMedium,
                    ),
                    Text(
                      entry.mood.name,
                      style: AppTypography.bodySmall.copyWith(color: color),
                    ),
                  ],
                ),
              ),
              // Mood score
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${entry.moodScore}/10',
                  style: AppTypography.labelSmall.copyWith(color: color),
                ),
              ),
            ],
          ),

          if (entry.reflection != null && entry.reflection!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              entry.reflection!,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          if (entry.gratitudeNote != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Text('✨'),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entry.gratitudeNote!,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.primaryDark,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Jun',
      'Jul', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  (String, Color) _moodData(EmotionType emotion) {
    return switch (emotion) {
      EmotionType.calm => ('😌', AppColors.calm),
      EmotionType.grateful => ('🙏', AppColors.grateful),
      EmotionType.hopeful => ('🌱', AppColors.hopeful),
      EmotionType.anxious => ('😰', AppColors.anxious),
      EmotionType.sad => ('💜', AppColors.sorrowful),
      EmotionType.lost => ('🧭', AppColors.sorrowful),
      EmotionType.angry => ('🔥', AppColors.anxious),
      EmotionType.lonely => ('🌙', AppColors.calm),
      EmotionType.neutral => ('😐', AppColors.textMuted),
    };
  }
}

class _AddEntrySheet extends ConsumerStatefulWidget {
  final Future<void> Function(JournalEntry) onSave;

  const _AddEntrySheet({required this.onSave});

  @override
  ConsumerState<_AddEntrySheet> createState() => _AddEntrySheetState();
}

class _AddEntrySheetState extends ConsumerState<_AddEntrySheet> {
  EmotionType _selectedMood = EmotionType.neutral;
  int _moodScore = 5;
  final _reflectionCtrl = TextEditingController();
  final _gratitudeCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _reflectionCtrl.dispose();
    _gratitudeCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final supabase = ref.read(supabaseServiceProvider);
    if (!supabase.isAuthenticated) return;

    setState(() => _isSaving = true);

    final entry = JournalEntry(
      id: const Uuid().v4(),
      userId: supabase.currentUser!.id,
      date: DateTime.now(),
      mood: _selectedMood,
      reflection: _reflectionCtrl.text.trim().isEmpty ? null : _reflectionCtrl.text.trim(),
      gratitudeNote: _gratitudeCtrl.text.trim().isEmpty ? null : _gratitudeCtrl.text.trim(),
      moodScore: _moodScore,
    );

    await widget.onSave(entry);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        top: 24,
        left: 24,
        right: 24,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Text('Comment tu te sens ?', style: AppTypography.titleLarge),
            const SizedBox(height: 16),

            // Mood selector
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: EmotionType.values.where((e) => e != EmotionType.neutral).map((e) {
                final (emoji, color) = _moodEmoji(e);
                final selected = _selectedMood == e;
                return GestureDetector(
                  onTap: () => setState(() => _selectedMood = e),
                  child: AnimatedContainer(
                    duration: 200.ms,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? color.withOpacity(0.15) : AppColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? color : AppColors.border,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Text(emoji, style: const TextStyle(fontSize: 20)),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            // Score slider
            Text('Niveau d\'énergie : $_moodScore/10', style: AppTypography.titleMedium),
            Slider(
              value: _moodScore.toDouble(),
              min: 1,
              max: 10,
              divisions: 9,
              activeColor: AppColors.primary,
              onChanged: (v) => setState(() => _moodScore = v.round()),
            ),

            const SizedBox(height: 16),

            // Reflection
            Text('Ta réflexion du jour', style: AppTypography.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _reflectionCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Qu\'est-ce que tu as vécu aujourd\'hui ?',
              ),
            ),

            const SizedBox(height: 16),

            // Gratitude
            Text('Gratitude — Alhamdulillah pour...', style: AppTypography.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _gratitudeCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Une bénédiction d\'aujourd\'hui...',
              ),
            ),

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Enregistrer'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  (String, Color) _moodEmoji(EmotionType e) {
    return switch (e) {
      EmotionType.calm => ('😌', AppColors.calm),
      EmotionType.grateful => ('🙏', AppColors.grateful),
      EmotionType.hopeful => ('🌱', AppColors.hopeful),
      EmotionType.anxious => ('😰', AppColors.anxious),
      EmotionType.sad => ('😢', AppColors.sorrowful),
      EmotionType.lost => ('😶', AppColors.sorrowful),
      EmotionType.angry => ('😤', AppColors.anxious),
      EmotionType.lonely => ('🌙', AppColors.calm),
      EmotionType.neutral => ('😐', AppColors.textMuted),
    };
  }
}
