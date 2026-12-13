import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/repayment.dart';
import '../widgets/uzs_format.dart';

/// Screen 19: receipt for one repayment, with an option to delete it.
/// Deleting reverts the repayment, so the debt it paid comes back.
class RepaymentDetailScreen extends StatelessWidget {
  static const String routePath = '/groups/:groupId/repayments/:repaymentId';

  final String groupId;
  final String repaymentId;
  final Repayment? repayment;
  final Map<String, String> memberNames;
  final ValueChanged<String>? onDeleteRepayment;

  const RepaymentDetailScreen({
    super.key,
    required this.groupId,
    required this.repaymentId,
    this.repayment,
    this.memberNames = const {},
    this.onDeleteRepayment,
  });

  String _name(String memberId) => memberNames[memberId] ?? memberId;

  Future<void> _confirmDelete(BuildContext context, Repayment current) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete repayment?'),
        content: Text(
          '${_name(current.fromMemberId)} will owe '
          '${_name(current.toMemberId)} ${formatUzs(current.amountUzs)} again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    onDeleteRepayment?.call(current.id);
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/groups/$groupId/repayments');
    }
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(value, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = repayment;
    if (current == null || current.groupId != groupId) {
      return Scaffold(
        appBar: AppBar(title: const Text('Repayment')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Repayment not found.\nIt may have been deleted.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Repayment'), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatUzs(current.amountUzs),
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const Divider(height: 24),
                    _row(context, 'Paid by', _name(current.fromMemberId)),
                    _row(context, 'Received by', _name(current.toMemberId)),
                    _row(
                      context,
                      'Method',
                      current.methodNote.isEmpty ? '-' : current.methodNote,
                    ),
                    _row(context, 'Date', formatDateTime(current.createdAt)),
                    _row(context, 'Record ID', current.id),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'This is only a record. The money was paid outside SplitSplit.',
            ),
            if (onDeleteRepayment != null) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => _confirmDelete(context, current),
                icon: const Icon(Icons.undo),
                label: const Text('Delete and revert'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
