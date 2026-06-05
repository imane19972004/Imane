import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/providers/language_provider.dart';
import '../../auth/providers/auth_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _localLang = 'fr';
  String _localConvLang = 'fr';
  bool _localNotifs = true;
  bool _localDailyVerse = true;

  @override
  void initState() {
    super.initState();
    _loadLocalSettings();
  }

  Future<void> _loadLocalSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() {
      _localLang = prefs.getString('setting_lang') ?? 'fr';
      _localConvLang = prefs.getString('setting_conv_lang') ?? 'fr';
      _localNotifs = prefs.getBool('setting_notifs') ?? true;
      _localDailyVerse = prefs.getBool('setting_daily_verse') ?? true;
    });
  }

  Future<void> _saveLocal(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) await prefs.setBool(key, value);
    if (value is String) await prefs.setString(key, value);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentUserProfileProvider);
    final s = AppStrings.of(ref.watch(appLangProvider));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(s.settings, style: AppTypography.titleLarge),
      ),
      body: Directionality(
        textDirection: s.dir,
        child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (profile != null) _ProfileCard(profile: profile),

          const SizedBox(height: 24),

          _SettingsSection(
            title: s.settingsLang,
            children: [
              _SettingsTile(
                icon: Icons.language_outlined,
                title: s.settingsAppLang,
                subtitle: _langLabel(profile?.appLanguage?.name ?? _localLang),
                onTap: () => _showLanguagePicker(context, ref, profile),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _SettingsSection(
            title: s.settingsNotifs,
            children: [
              _SettingsTile(
                icon: Icons.notifications_outlined,
                title: s.settingsDailyR,
                trailing: Switch(
                  value: profile?.notificationsEnabled ?? _localNotifs,
                  activeColor: AppColors.primary,
                  onChanged: (v) {
                    setState(() => _localNotifs = v);
                    _saveLocal('setting_notifs', v);
                    if (profile != null) _updateProfile(ref, profile.copyWith(notificationsEnabled: v));
                  },
                ),
              ),
              _SettingsTile(
                icon: Icons.auto_awesome_outlined,
                title: s.settingsDailyV,
                trailing: Switch(
                  value: profile?.dailyVerseEnabled ?? _localDailyVerse,
                  activeColor: AppColors.primary,
                  onChanged: (v) {
                    setState(() => _localDailyVerse = v);
                    _saveLocal('setting_daily_verse', v);
                    if (profile != null) _updateProfile(ref, profile.copyWith(dailyVerseEnabled: v));
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _SettingsSection(
            title: s.settingsAccount,
            children: [
              _SettingsTile(
                icon: Icons.shield_outlined,
                title: s.settingsPrivacy,
                onTap: () => _showPrivacy(context),
              ),
              _SettingsTile(
                icon: Icons.help_outline,
                title: s.settingsAbout,
                onTap: () => _showAbout(context),
              ),
              _SettingsTile(
                icon: Icons.logout,
                title: s.settingsSignOut,
                textColor: AppColors.error,
                onTap: () => _signOut(context, ref),
              ),
            ],
          ),

          const SizedBox(height: 32),

          Center(
            child: Column(
              children: [
                Text(
                  'إيمان',
                  style: AppTypography.arabicMedium.copyWith(
                    color: AppColors.textMuted,
                  ),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 4),
                Text(
                  'v1.0.0 — Imane (Faith) — Fait avec amour pour la Ummah',
                  style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Future<void> _updateProfile(WidgetRef ref, UserProfile? profile) async {
    if (profile == null) return;
    await ref.read(authProvider.notifier).updateProfile(profile);
  }

  void _showLanguagePicker(BuildContext ctx, WidgetRef ref, UserProfile? profile) {
    showModalBottomSheet(
      context: ctx,
      builder: (_) => _PickerSheet(
        title: 'Langue de l\'app',
        options: const [('Français', 'fr'), ('العربية', 'ar'), ('English', 'en')],
        selected: profile?.appLanguage.name ?? _localLang,
        onSelect: (lang) {
          setState(() => _localLang = lang);
          // Change la langue de TOUTE l'interface
          ref.read(appLangProvider.notifier).setLang(lang);
          if (profile != null) {
            final newLang = AppLanguage.values.firstWhere((l) => l.name == lang);
            _updateProfile(ref, profile.copyWith(appLanguage: newLang));
          }
        },
      ),
    );
  }

  void _showPreferredLangPicker(BuildContext ctx, WidgetRef ref, UserProfile? profile) {
    showModalBottomSheet(
      context: ctx,
      builder: (_) => _PickerSheet(
        title: 'Langue de conversation',
        options: const [
          ('Français', 'fr'),
          ('Darija (المغربية)', 'darija'),
          ('العربية الفصحى', 'ar'),
          ('English', 'en'),
        ],
        selected: profile?.preferredLanguage.name ?? _localConvLang,
        onSelect: (lang) {
          setState(() => _localConvLang = lang);
          // Met à jour le provider global → Imane répond dans cette langue
          ref.read(conversationLangProvider.notifier).setLanguage(lang);
          if (profile != null) {
            final newLang = PreferredLanguage.values.firstWhere((l) => l.name == lang);
            _updateProfile(ref, profile.copyWith(preferredLanguage: newLang));
          }
        },
      ),
    );
  }

  void _showPrivacy(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(child: Text('Confidentialité', style: AppTypography.titleLarge)),
              const SizedBox(height: 20),
              _PrivacyItem('Données locales', 'Tes conversations, versets favoris et entrées de journal sont stockés localement sur ton appareil. Aucune donnée personnelle n\'est partagée avec des tiers.'),
              _PrivacyItem('Intelligence Artificielle', 'Tes messages sont envoyés à Groq (modèle Llama) pour générer les réponses. Groq ne conserve pas les messages au-delà du traitement.'),
              _PrivacyItem('Versets du Coran', 'Les versets sont issus d\'une base locale — aucune requête externe pour les afficher.'),
              _PrivacyItem('Compte Supabase', 'Si tu crées un compte, tes données sont synchronisées de façon sécurisée avec Supabase.'),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  void _showAbout(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Center(
                child: Text('إ', style: TextStyle(fontFamily: 'Amiri', fontSize: 36, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 16),
            Text('Imane — إيمان', style: AppTypography.titleLarge),
            const SizedBox(height: 4),
            Text('Version 1.0.0', style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted)),
            const SizedBox(height: 16),
            Text(
              'Imane est ta compagne spirituelle — un espace calme pour te recentrer, trouver du réconfort dans les paroles d\'Allah, et te rappeler que tu n\'es jamais seul(e).',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary, height: 1.7),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
              style: AppTypography.arabicMedium.copyWith(color: AppColors.primary),
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext ctx, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (c) => AlertDialog(
        title: const Text('Se déconnecter'),
        content: const Text('Es-tu sûr(e) de vouloir te déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Déconnecter',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).signOut();
      if (ctx.mounted) ctx.go('/onboarding');
    }
  }

  String _langLabel(String lang) => switch (lang) {
    'ar' => 'العربية', 'en' => 'English', _ => 'Français',
  };

  String _preferredLangLabel(String lang) => switch (lang) {
    'ar' => 'العربية', 'en' => 'English', 'darija' => 'Darija', _ => 'Français',
  };
}

// ─── Sub-widgets ────────────────────────────────────────────────────────────

class _ProfileCard extends StatelessWidget {
  final UserProfile profile;
  const _ProfileCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white.withOpacity(0.2),
            child: Text(
              profile.firstName[0].toUpperCase(),
              style: AppTypography.headlineMedium.copyWith(color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.firstName,
                  style: AppTypography.titleLarge.copyWith(color: Colors.white),
                ),
                Text(
                  profile.email ?? '',
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _Stat(label: '🔥 Streak', value: '${profile.streak}j'),
                    const SizedBox(width: 16),
                    _Stat(
                        label: '💬 Conversations',
                        value: '${profile.totalConversations}'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withOpacity(0.7),
              fontSize: 10,
            )),
        Text(value,
            style: AppTypography.labelLarge.copyWith(color: Colors.white)),
      ],
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SettingsSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textMuted,
              letterSpacing: 1.5,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            children: children
                .asMap()
                .entries
                .map((e) => Column(
                      children: [
                        e.value,
                        if (e.key < children.length - 1)
                          const Divider(
                            height: 1,
                            indent: 56,
                            color: AppColors.divider,
                          ),
                      ],
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? textColor;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: textColor ?? AppColors.textSecondary, size: 22),
      title: Text(
        title,
        style: AppTypography.bodyMedium.copyWith(
          color: textColor ?? AppColors.textPrimary,
        ),
      ),
      subtitle: subtitle != null
          ? Text(subtitle!,
              style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted))
          : null,
      trailing: trailing ??
          (onTap != null
              ? const Icon(Icons.chevron_right, color: AppColors.textMuted)
              : null),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}

class _PrivacyItem extends StatelessWidget {
  final String title;
  final String content;
  const _PrivacyItem(this.title, this.content);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.labelLarge.copyWith(color: AppColors.primary)),
          const SizedBox(height: 4),
          Text(content, style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary, height: 1.6)),
        ],
      ),
    );
  }
}

class _PickerSheet extends StatelessWidget {
  final String title;
  final List<(String, String)> options;
  final String selected;
  final void Function(String) onSelect;

  const _PickerSheet({
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: AppTypography.titleLarge),
          const SizedBox(height: 16),
          ...options.map((opt) => ListTile(
                title: Text(opt.$1, style: AppTypography.bodyLarge),
                trailing: opt.$2 == selected
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () {
                  onSelect(opt.$2);
                  Navigator.pop(context);
                },
              )),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
