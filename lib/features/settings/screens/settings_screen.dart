import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/models/user_profile.dart';
import '../../auth/providers/auth_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Paramètres', style: AppTypography.titleLarge),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile card
          if (profile != null) _ProfileCard(profile: profile),

          const SizedBox(height: 24),

          // Sections
          _SettingsSection(
            title: 'Langue',
            children: [
              _SettingsTile(
                icon: Icons.language_outlined,
                title: 'Langue de l\'app',
                subtitle: _langLabel(profile?.appLanguage ?? AppLanguage.fr),
                onTap: () => _showLanguagePicker(context, ref, profile),
              ),
              _SettingsTile(
                icon: Icons.chat_bubble_outline,
                title: 'Langue de conversation',
                subtitle: _preferredLangLabel(profile?.preferredLanguage ?? PreferredLanguage.fr),
                onTap: () => _showPreferredLangPicker(context, ref, profile),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _SettingsSection(
            title: 'Notifications',
            children: [
              _SettingsTile(
                icon: Icons.notifications_outlined,
                title: 'Rappels quotidiens',
                trailing: Switch(
                  value: profile?.notificationsEnabled ?? true,
                  activeColor: AppColors.primary,
                  onChanged: (v) => _updateProfile(
                    ref,
                    profile?.copyWith(notificationsEnabled: v),
                  ),
                ),
              ),
              _SettingsTile(
                icon: Icons.auto_awesome_outlined,
                title: 'Verset du jour',
                trailing: Switch(
                  value: profile?.dailyVerseEnabled ?? true,
                  activeColor: AppColors.primary,
                  onChanged: (v) => _updateProfile(
                    ref,
                    profile?.copyWith(dailyVerseEnabled: v),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _SettingsSection(
            title: 'Compte',
            children: [
              _SettingsTile(
                icon: Icons.shield_outlined,
                title: 'Confidentialité',
                onTap: () {},
              ),
              _SettingsTile(
                icon: Icons.help_outline,
                title: 'À propos de Sakeena',
                onTap: () {},
              ),
              _SettingsTile(
                icon: Icons.logout,
                title: 'Se déconnecter',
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
        options: [
          ('Français', 'fr'),
          ('العربية', 'ar'),
          ('English', 'en'),
        ],
        selected: profile?.appLanguage.name ?? 'fr',
        onSelect: (lang) {
          final newLang = AppLanguage.values.firstWhere((l) => l.name == lang);
          _updateProfile(ref, profile?.copyWith(appLanguage: newLang));
        },
      ),
    );
  }

  void _showPreferredLangPicker(BuildContext ctx, WidgetRef ref, UserProfile? profile) {
    showModalBottomSheet(
      context: ctx,
      builder: (_) => _PickerSheet(
        title: 'Langue de conversation',
        options: [
          ('Français', 'fr'),
          ('Darija (المغربية)', 'darija'),
          ('العربية الفصحى', 'ar'),
          ('English', 'en'),
        ],
        selected: profile?.preferredLanguage.name ?? 'fr',
        onSelect: (lang) {
          final newLang = PreferredLanguage.values.firstWhere((l) => l.name == lang);
          _updateProfile(ref, profile?.copyWith(preferredLanguage: newLang));
        },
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

  String _langLabel(AppLanguage lang) {
    return switch (lang) {
      AppLanguage.fr => 'Français',
      AppLanguage.ar => 'العربية',
      AppLanguage.en => 'English',
    };
  }

  String _preferredLangLabel(PreferredLanguage lang) {
    return switch (lang) {
      PreferredLanguage.fr => 'Français',
      PreferredLanguage.ar => 'العربية',
      PreferredLanguage.en => 'English',
      PreferredLanguage.darija => 'Darija',
    };
  }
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
