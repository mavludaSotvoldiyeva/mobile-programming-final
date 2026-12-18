import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/ai_suggestion.dart';
import '../../state/ai_settings_provider.dart';
import '../widgets/ai_state_widgets.dart';
import '../widgets/uzs_format.dart';

/// Screen 30 - paste a Telegram message, Gemini returns title, total UZS and category.
class AiTelegramParserScreen extends ConsumerStatefulWidget {
  const AiTelegramParserScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<AiTelegramParserScreen> createState() => _AiTelegramParserScreenState();
}

class _AiTelegramParserScreenState extends ConsumerState<AiTelegramParserScreen> {
  static const _example = 'Paid 140000 for electricity and 60000 for detergent';

  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _parse() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    ref.read(aiParserProvider.notifier).parse(_messageController.text.trim());
  }

  Future<void> _save(AiParsedExpense expense) async {
    await ref.read(aiInsightsProvider(widget.groupId).notifier).saveParsedExpense(expense);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved to AI insights')));
  }

  /// Opens Mavluda's Add Expense form with the AI values in the query string.
  void _addAsExpense(AiParsedExpense expense) {
    context.push(Uri(
      path: '/groups/${widget.groupId}/expenses/add',
      queryParameters: {'title': expense.title, 'amount': '${expense.amountUzs}', 'category': expense.category},
    ).toString());
  }

  @override
  Widget build(BuildContext context) {
    final parsed = ref.watch(aiParserProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('AI Telegram Parser')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Form(
            key: _formKey,
            child: TextFormField(
              controller: _messageController,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Telegram message',
                hintText: _example,
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty) ? 'Paste a message first' : null,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _messageController.text = _example,
              child: const Text('Use example message'),
            ),
          ),
          FilledButton.icon(
            onPressed: parsed is AsyncLoading ? null : _parse,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Parse with AI'),
          ),
          const SizedBox(height: 24),
          switch (parsed) {
            AsyncData(value: final expense?) => _ResultCard(
                expense: expense,
                onSave: () => _save(expense),
                onAddExpense: () => _addAsExpense(expense),
              ),
            AsyncData() => const AiEmptyHint(
                icon: Icons.chat_outlined,
                message: 'Paste a Telegram expense message and tap "Parse with AI".',
              ),
            AsyncError(:final error) => AiErrorRetry(error: error, onRetry: _parse),
            _ => const AiLoadingHint(message: 'Gemini is reading the message...'),
          },
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.expense, required this.onSave, required this.onAddExpense});

  final AiParsedExpense expense;
  final VoidCallback onSave;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Gemini found', style: text.labelLarge),
            const SizedBox(height: 8),
            Text(expense.title, style: text.titleLarge),
            Text(formatUzs(expense.amountUzs), style: text.headlineSmall),
            const SizedBox(height: 8),
            Chip(label: Text(expense.category)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onSave,
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: const Text('Save'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onAddExpense,
                    icon: const Icon(Icons.add),
                    label: const Text('Add expense'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
