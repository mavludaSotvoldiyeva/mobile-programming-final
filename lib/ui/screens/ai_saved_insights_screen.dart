import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/ai_suggestion.dart';
import '../../state/ai_settings_provider.dart';
import '../widgets/ai_state_widgets.dart';

/// Screen 32 - AI results saved on this phone (SharedPreferences).
class AiSavedInsightsScreen extends ConsumerWidget {
  const AiSavedInsightsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insights = ref.watch(aiInsightsProvider(groupId));
    return Scaffold(
      appBar: AppBar(title: const Text('Saved AI Insights')),
      body: switch (insights) {
        AsyncData(:final value) when value.isEmpty => Center(
            child: AiEmptyHint(
              icon: Icons.bookmarks_outlined,
              message: 'No saved insights yet.\nParse a Telegram message or get budget tips, then tap Save.',
              action: FilledButton(
                onPressed: () => context.push('/groups/$groupId/ai/parser'),
                child: const Text('Open Telegram Parser'),
              ),
            ),
          ),
        AsyncData(:final value) => ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: value.length,
            itemBuilder: (context, index) => _InsightCard(
              insight: value[index],
              onDelete: () => ref.read(aiInsightsProvider(groupId).notifier).delete(value[index].id),
            ),
          ),
        AsyncError(:final error) => Center(
            child: AiErrorRetry(error: error, onRetry: () => ref.invalidate(aiInsightsProvider(groupId))),
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight, required this.onDelete});

  final AiInsight insight;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final date = insight.createdAt;
    final day = '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
    return Card(
      child: ListTile(
        leading: Icon(insight.type == AiInsightType.budgetReport ? Icons.savings_outlined : Icons.chat_outlined),
        title: Text(insight.title),
        subtitle: Text('${insight.details}\n$day'),
        isThreeLine: true,
        trailing: IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: onDelete),
      ),
    );
  }
}
