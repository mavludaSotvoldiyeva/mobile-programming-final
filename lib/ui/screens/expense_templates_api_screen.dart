import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/roommate.dart';
import '../widgets/async_state_view.dart';
import '../widgets/uzs_format.dart';

/// Screen 28: Loads common student household expenses from the cloud
/// templates REST endpoint (Loading, Error + Retry, Empty) to quick-add.
/// Owned by Member 4 (Dilnavoz Sultonova).
class ExpenseTemplatesApiScreen extends StatelessWidget {
  static const String routePath = '/groups/:groupId/templates';

  final String groupId;
  final AsyncValue<List<ExpenseTemplate>> templates;
  final List<Roommate> roommates;
  final VoidCallback onRetry;

  /// Called with the chosen template and the id of the roommate who paid.
  final void Function(ExpenseTemplate template, String payerId)? onQuickAdd;

  const ExpenseTemplatesApiScreen({
    super.key,
    required this.groupId,
    required this.templates,
    required this.onRetry,
    this.roommates = const [],
    this.onQuickAdd,
  });

  Future<void> _showQuickAddDialog(
    BuildContext context,
    ExpenseTemplate template,
  ) async {
    if (roommates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add roommates to this group first.')),
      );
      return;
    }

    String payerId = roommates.first.id;
    // Same split as the balances: leftover soums go one each to some
    // roommates, e.g. 100,000 / 3 = 33,334 + 33,333 + 33,333.
    final baseShare = template.amountUzs ~/ roommates.length;
    final hasLeftover = template.amountUzs % roommates.length != 0;
    final shareText = hasLeftover
        ? '${formatUzs(baseShare)} or ${formatUzs(baseShare + 1)} each'
        : '${formatUzs(baseShare)} each';

    final confirmedPayer = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('Add "${template.title}"'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${formatUzs(template.amountUzs)} ÷ ${roommates.length} '
                '= $shareText',
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: payerId,
                decoration: const InputDecoration(
                  labelText: 'Paid by',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final roommate in roommates)
                    DropdownMenuItem(
                      value: roommate.id,
                      child: Text(roommate.name),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => payerId = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(payerId),
              child: const Text('Add Expense'),
            ),
          ],
        ),
      ),
    );

    if (confirmedPayer == null || !context.mounted) return;

    onQuickAdd?.call(template, confirmedPayer);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${template.title} added to expenses')),
    );

    if (GoRouter.maybeOf(context) != null) {
      context.go('/groups/$groupId/expenses');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Templates'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: onRetry,
          ),
        ],
      ),
      body: SafeArea(
        child: AsyncStateView<List<ExpenseTemplate>>(
          value: templates,
          onRetry: onRetry,
          isEmpty: (list) => list.isEmpty,
          loadingMessage: 'Loading templates...',
          emptyTitle: 'No Templates Found',
          emptyMessage: 'The templates service returned an empty list.',
          emptyIcon: Icons.receipt_long_outlined,
          dataBuilder: (list) => RefreshIndicator(
            onRefresh: () async => onRetry(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final template = list[index];
                return Card(
                  child: ListTile(
                    leading: Icon(_iconFor(template.category)),
                    title: Text(
                      template.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      template.note.isEmpty
                          ? template.category
                          : '${template.category} · ${template.note}',
                    ),
                    trailing: Text(
                      formatUzs(template.amountUzs),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () => _showQuickAddDialog(context, template),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  IconData _iconFor(String category) {
    switch (category) {
      case 'groceries':
        return Icons.shopping_basket_outlined;
      case 'utilities':
        return Icons.bolt_outlined;
      case 'internet':
        return Icons.wifi;
      case 'cleaning':
        return Icons.cleaning_services_outlined;
      case 'rent':
        return Icons.home_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }
}
