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
    final colors = Theme.of(context).colorScheme;
    final hasKey = ref.watch(geminiApiKeyProvider).isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('AI Assistant')),
      endDrawer: AppDrawerNav(groupId: groupId),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: colors.primaryContainer,
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.auto_awesome, color: colors.onPrimaryContainer),
                  const SizedBox(height: 12),
                  Text(
                    hasKey ? 'Ask Gemini' : 'Connect Gemini',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(color: colors.onPrimaryContainer),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    hasKey ? 'Review a Telegram message or explore your flat’s spending.' : 'Add your key to parse messages and get saving tips. Your checklist and saved results work offline.',
                    style: TextStyle(color: colors.onPrimaryContainer),
                  ),
                  if (!hasKey) ...[
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => context.push('/settings'),
                      icon: const Icon(Icons.key),
                      label: const Text('Add key in Settings'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _ToolCard(
            icon: Icons.chat_outlined,
            title: 'Telegram Parser',
            subtitle: 'Extract the title, amount and category',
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
            subtitle: 'Track purchases for this flat on this device',
            onTap: () => context.push('/groups/$groupId/checklist'),
          ),
        ],
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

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
