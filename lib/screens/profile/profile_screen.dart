import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/settings_controller.dart';
import '../../controllers/study_controller.dart';
import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../models.dart';
import '../../widgets/lilo_ui.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _editName(
      BuildContext context, WidgetRef ref, String currentName) async {
    final controller = TextEditingController(text: currentName);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 80,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Display name'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Save')),
        ],
      ),
    );
    final updatedName = name?.trim() ?? '';
    controller.dispose();
    if (updatedName.isEmpty || !context.mounted) return;
    try {
      final api = await ApiClient.fromStoredSession();
      await api.updateProfile(
        displayName: updatedName,
        preferredLanguage:
            ref.read(settingsControllerProvider).locale.languageCode,
      );
      ref.invalidate(profileProvider);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not update profile: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final settingsController = ref.read(settingsControllerProvider.notifier);
    final profile = ref.watch(profileProvider);
    final statistics = ref.watch(studyStatisticsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('profileTitle'),
            style: const TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: () => ref.read(authStateProvider).logout(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_outlined, size: 42),
              const SizedBox(height: 10),
              const Text('Profile could not be loaded',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(error.toString(), textAlign: TextAlign.center),
              TextButton(
                  onPressed: () => ref.invalidate(profileProvider),
                  child: const Text('Try again')),
            ]),
          ),
        ),
        data: (user) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
          children: [
            LiloCard(
              color: AppColors.lavender,
              child: Column(children: [
                const LiloAvatar(size: 86),
                const SizedBox(height: 12),
                Text(user.displayName,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w900)),
                if (user.email != null) ...[
                  const SizedBox(height: 4),
                  Text(user.email!,
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 12)),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _editName(context, ref, user.displayName),
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit profile'),
                ),
                const SizedBox(height: 8),
                statistics.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, __) => const Text('Study totals are unavailable',
                      style: TextStyle(fontSize: 11, color: AppColors.muted)),
                  data: (stats) => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _Stat(formatDuration(stats.totalSeconds), 'STUDIED'),
                        _Stat('${stats.streak}', 'DAY STREAK'),
                        _Stat('${stats.week.length}', 'DAYS TRACKED'),
                      ]),
                ),
              ]),
            ),
            const SizedBox(height: 23),
            SectionHeading(context.tr('settings')),
            LiloCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.language_rounded,
                      color: AppColors.purple),
                  title: Text(context.tr('language'),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: DropdownButton<String>(
                    value: settings.locale.languageCode,
                    underline: const SizedBox(),
                    items: [
                      DropdownMenuItem(
                          value: 'en', child: Text(context.tr('english'))),
                      DropdownMenuItem(
                          value: 'fr', child: Text(context.tr('french'))),
                      DropdownMenuItem(
                          value: 'ar', child: Text(context.tr('arabic'))),
                    ],
                    onChanged: (value) async {
                      if (value == null) return;
                      settingsController.setLanguage(value);
                      try {
                        final api = await ApiClient.fromStoredSession();
                        await api.updateProfile(
                          displayName: user.displayName,
                          avatarUrl: user.avatarUrl,
                          preferredLanguage: value,
                        );
                        ref.invalidate(profileProvider);
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(
                                  'Language saved on this device; server update failed: $error')));
                        }
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.dark_mode_outlined,
                      color: AppColors.purple),
                  title: Text(context.tr('dark'),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  value: settings.themeMode == ThemeMode.dark,
                  onChanged: (_) => settingsController.toggleTheme(),
                  activeThumbColor: AppColors.purple,
                ),
              ]),
            ),
            const SizedBox(height: 20),
            const Center(
                child: Text('Made with ☕ and focus · Lilo Study',
                    style: TextStyle(color: AppColors.muted, fontSize: 10))),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(
                fontSize: 9,
                color: AppColors.muted,
                fontWeight: FontWeight.w800)),
      ]);
}
