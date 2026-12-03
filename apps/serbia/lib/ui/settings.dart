import 'package:flutter/material.dart';

import '../l10n/gen/serbia_strings.dart';
import '../platform.dart';
import 'controller.dart';
import 'reference.dart';
import 'theme.dart';

class SerbiaSettingsPage extends StatefulWidget {
  const SerbiaSettingsPage({super.key, required this.controller});
  final SerbiaController controller;

  @override
  State<SerbiaSettingsPage> createState() => _SerbiaSettingsPageState();
}

class _SerbiaSettingsPageState extends State<SerbiaSettingsPage> {
  bool _updatingReminder = false;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final controller = widget.controller;
    return Scaffold(
      appBar: AppBar(title: Text(strings.settings)),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final settings = controller.progress.settings;
          final themes = {
            'system': strings.systemTheme,
            'light': strings.lightTheme,
            'dark': strings.darkTheme,
          };
          return PageList(
            children: [
              SectionTitle(strings.appearance),
              Panel(
                padding: const EdgeInsets.fromLTRB(14, 4, 12, 4),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: themes.containsKey(settings.themeMode)
                        ? settings.themeMode
                        : 'system',
                    isExpanded: true,
                    items: [
                      for (final entry in themes.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (value) async {
                      if (value != null) {
                        await controller.updateSettings(
                          settings.copyWith(themeMode: value),
                        );
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SectionTitle(strings.practice),
              Panel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      value: settings.confirmAnswerEnabled,
                      title: Text(strings.confirmInPractice),
                      subtitle: Text(strings.confirmInPracticeDetail),
                      onChanged: (value) => controller.updateSettings(
                        controller.progress.settings.copyWith(
                          confirmAnswerEnabled: value,
                        ),
                      ),
                    ),
                    SwitchListTile(
                      value: settings.voiceEnabled,
                      title: Text(strings.readAloud),
                      subtitle: Text(strings.readAloudDetail),
                      onChanged: (value) => controller.updateSettings(
                        controller.progress.settings.copyWith(
                          voiceEnabled: value,
                        ),
                      ),
                    ),
                    SwitchListTile(
                      value: settings.soundEnabled,
                      title: Text(strings.sound),
                      onChanged: (value) => controller.updateSettings(
                        controller.progress.settings.copyWith(
                          soundEnabled: value,
                        ),
                      ),
                    ),
                    SwitchListTile(
                      value: settings.hapticsEnabled,
                      title: Text(strings.haptics),
                      onChanged: (value) => controller.updateSettings(
                        controller.progress.settings.copyWith(
                          hapticsEnabled: value,
                        ),
                      ),
                    ),
                    SwitchListTile(
                      value: settings.remindersEnabled,
                      title: Text(strings.reminders),
                      subtitle: Text(strings.remindersDetail),
                      onChanged: _updatingReminder ? null : _toggleReminder,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              IconTile(
                icon: Icons.info_outline_rounded,
                title: strings.sources,
                onTap: () => showSerbiaSources(context),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _reset,
                child: Text(
                  strings.reset,
                  style: TextStyle(color: context.scheme.error),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _toggleReminder(bool enabled) async {
    setState(() => _updatingReminder = true);
    try {
      final success = await SerbiaPlatform.setDailyReminder(enabled);
      if (success) {
        final controller = widget.controller;
        await controller.updateSettings(
          controller.progress.settings.copyWith(remindersEnabled: enabled),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(SerbiaStrings.of(context).reminderUnavailable),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingReminder = false);
    }
  }

  Future<void> _reset() async {
    final strings = SerbiaStrings.of(context);
    final reset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.resetTitle),
        content: Text(strings.resetDetail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.delete),
          ),
        ],
      ),
    );
    if (reset != true || !mounted) return;
    await widget.controller.store.resetProgress();
    await widget.controller.refresh();
  }
}
