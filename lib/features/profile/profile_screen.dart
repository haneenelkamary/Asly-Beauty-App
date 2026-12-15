import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/localization/app_localizations.dart';
import '../../app/routes.dart';
import '../../core/utils/labels.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/page_scaffold.dart';
import '../../core/widgets/section_header.dart';
import '../../providers/journal_providers.dart';
import '../../providers/routine_providers.dart';
import '../../providers/settings_providers.dart';

/// My Profile: a local (guest) profile, skin journal, settings (language, theme), admin entry and About.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(skinProfileProvider);
    final journalCount = ref.watch(journalProvider).length;
    final theme = ref.watch(themeModeProvider);
    final language = ref.watch(localeProvider).languageCode;
    final scheme = Theme.of(context).colorScheme;

    return PageScaffold(
      title: context.t('nav_profile'),
      maxWidth: 800,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            title: context.t('skin_profile'),
            trailing: TextButton(
              onPressed: () => context.push(Routes.questionnaire),
              child: Text(profile == null ? context.t('take_questionnaire') : context.t('edit_answers')),
            ),
            child: profile == null
                ? Text(context.t('profile_not_set'), style: TextStyle(color: scheme.onSurfaceVariant))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${context.t('q_skin_type')} ${labelOf(context, 'skin_', profile.skinType)}'),
                      const SizedBox(height: 4),
                      Text('${context.t('q_sensitivity')} ${labelOf(context, 'level_', profile.sensitivity)}'),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final c in profile.concerns) Chip(label: Text(labelOf(context, 'concern_', c))),
                        ],
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.edit_note),
              title: Text(context.t('skin_journal')),
              subtitle: Text(context.t('journal_count', [journalCount])),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(Routes.journal),
            ),
          ),
          SectionHeader(title: context.t('settings')),
          SectionCard(
            title: context.t('language'),
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'en', label: Text('English')),
                ButtonSegment(value: 'ar', label: Text('العربية')),
              ],
              selected: {language},
              onSelectionChanged: (s) => ref.read(localeProvider.notifier).set(s.first),
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: context.t('theme'),
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: const Icon(Icons.light_mode_outlined),
                  label: Text(context.t('theme_light')),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: const Icon(Icons.dark_mode_outlined),
                  label: Text(context.t('theme_dark')),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: const Icon(Icons.brightness_auto_outlined),
                  label: Text(context.t('theme_system')),
                ),
              ],
              selected: {theme},
              onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.admin_panel_settings_outlined),
              title: Text(context.t('local_admin')),
              subtitle: Text(context.t('local_admin_hint')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(Routes.admin),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(context.t('about')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showAbout(context),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            context.t('guest_note'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('about')),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(child: AppLogo(width: 140)),
                const SizedBox(height: 12),
                Text(ctx.t('about_text')),
                const SizedBox(height: 10),
                Text(ctx.t('about_data')),
                const SizedBox(height: 10),
                Text(ctx.t('disclaimer')),
                const SizedBox(height: 10),
                const Text('Version 2.0.0'),
              ],
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('close')))],
      ),
    );
  }
}
