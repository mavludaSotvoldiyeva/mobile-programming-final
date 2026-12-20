import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/ai_suggestion.dart';
import '../../state/ai_settings_provider.dart';
import '../widgets/ai_state_widgets.dart';
import '../widgets/uzs_format.dart';

/// Screen 31 - sends the flat's expenses to Gemini and shows saving tips in UZS.
class AiBudgetAdvisorScreen extends ConsumerWidget {
  const AiBudgetAdvisorScreen({super.key, required this.groupId, required this.input});

  final String groupId;
  final AdvisorInput input;

  Future<void> _saveReport(BuildContext context, WidgetRef ref, AiBudgetReport report) async {
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(aiInsightsProvider(groupId).notifier).saveBudgetReport(report);
    if (!context.mounted) return;
    messenger.showSnackBar(const SnackBar(content: Text('Report saved to AI insights')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(aiAdvisorProvider(groupId));
    void generate() => ref.read(aiAdvisorProvider(groupId).notifier).generate(input);

    return Scaffold(
      appBar: AppBar(title: const Text('AI Budget Advisor')),
      body: input.expenses.isEmpty
          ? Center(
              child: AiEmptyHint(
                icon: Icons.receipt_long,
                message:
                    'No expenses in this flat yet.\nAdd some, then come back for AI saving tips.',
                action: FilledButton(
                  onPressed: () => context.push('/groups/$groupId/expenses/add'),
                  child: const Text('Add expense'),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _SpendingSummary(input: input),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: report is AsyncLoading ? null : generate,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Get AI saving tips'),
                ),
                const SizedBox(height: 24),
                switch (report) {
                  AsyncData(value: final result?) => _ReportCard(
                    report: result,
                    onSave: () => _saveReport(context, ref, result),
                  ),
                  AsyncData() => const AiEmptyHint(
                    icon: Icons.savings_outlined,
                    message: 'Tap "Get AI saving tips" to send these expenses to Gemini.',
                  ),
                  AsyncError(:final error) => AiErrorRetry(error: error, onRetry: generate),
                  _ => const AiLoadingHint(message: 'Gemini is analysing your spending...'),
                },
              ],
            ),
    );
  }
}

class _SpendingSummary extends StatelessWidget {
  const _SpendingSummary({required this.input});

  final AdvisorInput input;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spent = input.totalSpentUzs;
    final budget = input.monthlyBudgetUzs;
    final difference = budget - spent;
    final count = input.expenses.length;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(input.groupName, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Text(formatUzs(spent), style: theme.textTheme.headlineSmall),
            Text(
              '$count ${count == 1 ? "expense" : "expenses"} · ${input.roommateCount} ${input.roommateCount == 1 ? "roommate" : "roommates"}',
            ),
            const SizedBox(height: 16),
            if (budget > 0) ...[
              LinearProgressIndicator(
                value: (spent / budget).clamp(0.0, 1.0),
                color: difference < 0 ? theme.colorScheme.error : null,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 8),
              Text('Monthly budget: ${formatUzs(budget)}'),
              Text(
                difference < 0
                    ? '${formatUzs(-difference)} over budget'
                    : '${formatUzs(difference)} remaining',
                style: TextStyle(
                  color: difference < 0 ? theme.colorScheme.error : theme.colorScheme.primary,
                ),
              ),
            ] else
              const Text('No monthly budget set'),
          ],
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.onSave});

  final AiBudgetReport report;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Gemini says', style: text.labelLarge),
            const SizedBox(height: 8),
            Text(report.summary),
            const SizedBox(height: 12),
            for (final tip in report.tips)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_outline, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(tip)),
                  ],
                ),
              ),
            Text(
              'Possible saving: ${formatUzs(report.monthlySavingsUzs)} a month',
              style: text.titleMedium,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onSave,
              icon: const Icon(Icons.bookmark_add_outlined),
              label: const Text('Save report'),
            ),
          ],
        ),
      ),
    );
  }
}
