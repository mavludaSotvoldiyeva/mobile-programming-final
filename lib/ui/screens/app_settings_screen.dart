import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/ai_suggestion.dart';
import '../../state/ai_settings_provider.dart';
import '../widgets/ai_state_widgets.dart';

/// Screen 34 - user name, theme and Gemini key saved in SharedPreferences, plus Reset Demo Data.
class AppSettingsScreen extends ConsumerStatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  ConsumerState<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends ConsumerState<AppSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _keyController = TextEditingController();
  bool _fieldsFilled = false;
  bool _hideKey = true;

  @override
  void dispose() {
    _nameController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(appSettingsProvider.notifier)
        .updateSettings(
          userName: _nameController.text.trim(),
          geminiApiKey: _keyController.text.trim(),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Settings saved')));
  }

  Future<void> _resetDemoData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset demo data?'),
        content: const Text(
          'Groups, expenses, repayments, roommates, checklists and AI insights on this phone will be deleted. Settings stay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(appSettingsProvider.notifier).resetDemoData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Demo data reset. Restart the app to reload the demo flat.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: switch (settings) {
        AsyncData(:final value) => _form(value),
        AsyncError(:final error) => Center(
          child: AiErrorRetry(error: error, onRetry: () => ref.invalidate(appSettingsProvider)),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _form(AppSettings settings) {
    if (!_fieldsFilled) {
      // Fill the text fields once with the saved values.
      _nameController.text = settings.userName;
      _keyController.text = settings.geminiApiKey;
      _fieldsFilled = true;
    }
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Default user name',
              border: OutlineInputBorder(),
            ),
            validator: (value) =>
                (value == null || value.trim().isEmpty) ? 'Name cannot be empty' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _keyController,
            obscureText: _hideKey,
            enableSuggestions: false,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: 'Gemini API key',
              helperText: 'Saved on this device. Sent to Google for AI requests.',
              helperMaxLines: 3,
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: Icon(_hideKey ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _hideKey = !_hideKey),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save'),
          ),
          const SizedBox(height: 24),
          Text('Theme', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('System'),
                icon: Icon(Icons.brightness_auto),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Light'),
                icon: Icon(Icons.light_mode),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Dark'),
                icon: Icon(Icons.dark_mode),
              ),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (selection) =>
                ref.read(appSettingsProvider.notifier).updateSettings(themeMode: selection.first),
          ),
          const SizedBox(height: 32),
          OutlinedButton.icon(
            onPressed: _resetDemoData,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Reset Demo Data'),
          ),
          TextButton(
            onPressed: () => context.push('/about'),
            child: const Text('About SplitSplit'),
          ),
        ],
      ),
    );
  }
}
