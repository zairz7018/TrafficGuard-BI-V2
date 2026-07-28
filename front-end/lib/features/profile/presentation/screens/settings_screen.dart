import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';

final _themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);
final _localeProvider = StateProvider<String>((ref) => 'fr');

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(_themeModeProvider);
    final locale = ref.watch(_localeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsSection(
            title: 'Apparence',
            isDark: isDark,
            children: [
              _SettingsItem(
                icon: Icons.palette_rounded,
                title: 'Thème',
                trailing: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_rounded, size: 16)),
                    ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_rounded, size: 16)),
                    ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_rounded, size: 16)),
                  ],
                  selected: {themeMode},
                  onSelectionChanged: (s) => ref
                      .read(_themeModeProvider.notifier)
                      .state = s.first,
                  style: SegmentedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsSection(
            title: 'Langue',
            isDark: isDark,
            children: [
              _SettingsItem(
                icon: Icons.language_rounded,
                title: 'Langue de l\'interface',
                trailing: DropdownButton<String>(
                  value: locale,
                  underline: const SizedBox(),
                  onChanged: (v) =>
                      ref.read(_localeProvider.notifier).state = v!,
                  items: const [
                    DropdownMenuItem(
                        value: 'fr',
                        child: Text('Français',
                            style: TextStyle(fontFamily: 'Cairo'))),
                    DropdownMenuItem(
                        value: 'ar',
                        child: Text('العربية',
                            style: TextStyle(fontFamily: 'Cairo'))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsSection(
            title: 'Notifications',
            isDark: isDark,
            children: [
              _SwitchItem(
                icon: Icons.notifications_active_rounded,
                title: 'Alertes critiques',
                subtitle: 'Recevoir des notifications pour les alertes urgentes',
                value: true,
                onChanged: (_) {},
              ),
              const Divider(height: 1),
              _SwitchItem(
                icon: Icons.gavel_rounded,
                title: 'Nouvelles infractions',
                subtitle: 'Notifier à chaque détection',
                value: false,
                onChanged: (_) {},
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsSection(
            title: 'À propos',
            isDark: isDark,
            children: [
              _InfoItem(
                icon: Icons.info_outline_rounded,
                title: 'Version',
                value: '1.0.0',
              ),
              const Divider(height: 1),
              _InfoItem(
                icon: Icons.shield_rounded,
                title: 'Application',
                value: 'TrafficGuard',
              ),
              const Divider(height: 1),
              _InfoItem(
                icon: Icons.code_rounded,
                title: 'Développé par',
                value: 'TrafficGuard Team',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final bool isDark;
  const _SettingsSection(
      {required this.title,
      required this.children,
      required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.cardLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color:
                    isDark ? AppColors.dividerDark : AppColors.dividerLight),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _SettingsItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget trailing;
  const _SettingsItem(
      {required this.icon, required this.title, required this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
              child: Text(title,
                  style: Theme.of(context).textTheme.bodyMedium)),
          trailing,
        ],
      ),
    );
  }
}

class _SwitchItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon, size: 18, color: AppColors.primary),
      title: Text(title, style: Theme.of(context).textTheme.bodyMedium),
      subtitle:
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      value: value,
      onChanged: onChanged,
      activeColor: AppColors.primary,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  const _InfoItem(
      {required this.icon, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
              child: Text(title,
                  style: Theme.of(context).textTheme.bodyMedium)),
          Text(value, style: Theme.of(context).textTheme.titleSmall),
        ],
      ),
    );
  }
}
