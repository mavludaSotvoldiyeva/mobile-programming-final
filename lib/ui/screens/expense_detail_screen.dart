import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/expense.dart';
import '../../models/roommate.dart';

class ExpenseDetailScreen extends StatelessWidget {
  final String groupId;
  final String expenseId;
  final Expense? expense;
  final List<Roommate> roommates;
  final VoidCallback? onEditTap;
  final ValueChanged<String>? onDeleteExpense;

  const ExpenseDetailScreen({
    super.key,
    required this.groupId,
    required this.expenseId,
    this.expense,
    this.roommates = const [],
    this.onEditTap,
    this.onDeleteExpense,
  });

  String _getMemberName(String id) {
    for (final member in roommates) {
      if (member.id == id) return member.name;
    }
    return id;
  }

  Future<void> _confirmDelete(BuildContext context, Expense current) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Expense'),
        content: Text('Delete "${current.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      onDeleteExpense?.call(current.id);
      if (context.mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/groups/$groupId/expenses');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = expense;
    if (current == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Expense Details')),
        body: const Center(child: Text('Expense not found')),
      );
    }

    final splitCount = current.sharedWith.length;
    final perPerson = splitCount > 0 ? current.amountUzs / splitCount : 0.0;
    final categoryName = current.category.name[0].toUpperCase() +
        current.category.name.substring(1);
    final formattedDate =
        '${current.createdAt.year}-${current.createdAt.month.toString().padLeft(2, '0')}-${current.createdAt.day.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: onEditTap ??
                () => context.go(
                      '/groups/$groupId/expenses/${current.id}/edit',
                    ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, current),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Chip(label: Text(categoryName)),
                  const SizedBox(height: 8),
                  Text(
                    current.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Total: ${current.amountUzs} UZS',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Divider(height: 24),
                  Text(
                    'Equal Split: ${current.amountUzs} UZS ÷ $splitCount = ${perPerson.toStringAsFixed(0)} UZS each',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('Paid By'),
            subtitle: Text(_getMemberName(current.paidBy)),
          ),
          ListTile(
            leading: const Icon(Icons.calendar_today),
            title: const Text('Date'),
            subtitle: Text(formattedDate),
          ),
          const SizedBox(height: 12),
          Text(
            'Shared With ($splitCount roommates)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...current.sharedWith.map(
            (id) => ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: Text(_getMemberName(id)),
              trailing: Text('${perPerson.toStringAsFixed(0)} UZS'),
            ),
          ),
        ],
      ),
    );
  }
}