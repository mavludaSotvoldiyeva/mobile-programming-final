import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/ai_settings_provider.dart';
import '../widgets/app_drawer_nav.dart';

/// Screen 29 - hub for the Gemini Cloud AI tools of one flat.
class AiAssistantHubScreen extends ConsumerWidget {
  const AiAssistantHubScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasKey = ref.watch(geminiApiKeyProvider).isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('AI Assistant')),
      endDrawer: AppDrawerNav(groupId: groupId),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.auto_awesome),
              title: const Text('Powered by Google Gemini'),
              subtitle: Text(hasKey
                  ? 'Cloud AI is ready. Pick a tool below.'
                  : 'Add your Gemini API key in Settings to use the AI tools.'),
              trailing: hasKey
                  ? null
                  : TextButton(onPressed: () => context.push('/settings'), child: const Text('Settings')),
            ),
          ),
          const SizedBox(height: 8),
          _ToolCard(
            icon: Icons.chat_outlined,
            title: 'Telegram Parser',
            subtitle: 'Paste a chat message, AI turns it into an expense',
            onTap: () => context.push('/groups/$groupId/ai/parser'),
          ),
          _ToolCard(
            icon: Icons.savings_outlined,
            title: 'Budget Advisor',
            subtitle: 'AI saving tips in UZS from this flat\'s expenses',
            onTap: () => context.push('/groups/$groupId/ai/advisor'),
          ),
          _ToolCard(
            icon: Icons.bookmarks_outlined,
            title: 'Saved Insights',
            subtitle: 'AI results saved on this phone',
            onTap: () => context.push('/groups/$groupId/ai/saved'),
          ),
          _ToolCard(
            icon: Icons.checklist,
            title: 'Shopping Checklist',
            subtitle: 'Shared to-buy list for the flat',
            onTap: () => context.push('/groups/$groupId/checklist'),
          ),
        ],
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
