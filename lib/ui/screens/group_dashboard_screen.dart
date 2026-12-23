import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../models/expense.dart';
import '../../models/group.dart';

/// Central hub for an apartment group showing spending, budget progress,
/// user balance summary, recent expenses, and navigation to all group modules.
class GroupDashboardScreen extends StatelessWidget {
  static const String routePath = '/groups/:groupId';

  final String groupId;
  final Group? group;
  final int userNetBalanceUzs;
  final List<Expense> recentExpenses;
  final bool isOwner;
  final VoidCallback? onAddMemberByUsername;
  final VoidCallback? onRefresh;

  const GroupDashboardScreen({
    super.key,
    required this.groupId,
    this.group,
    this.userNetBalanceUzs = 0,
    this.recentExpenses = const [],
    this.isOwner = true,
    this.onAddMemberByUsername,
    this.onRefresh,
  });

  String _formatUzs(int amount) {
    final digits = amount.abs().toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+$)'),
          (match) => '${match[1]},',
        );
    return '$digits UZS';
  }

  String _formatSignedUzs(int amount) {
    if (amount > 0) return '+${_formatUzs(amount)} to receive';
    if (amount < 0) return '-${_formatUzs(amount)} to pay';
    return '0 UZS (Settled)';
  }

  void _navigate(BuildContext context, String path, {bool push = false}) {
    if (GoRouter.maybeOf(context) == null) return;
    if (push) {
      context.push(path);
    } else {
      context.go(path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final displayGroup = group ??
        Group(
          id: groupId,
          name: 'Apartment Group',
          flatNumber: '',
          monthlyBudgetUzs: 0,
          memberCount: 1,
          totalSpentUzs: 0,
          createdAt: DateTime.now(),
        );

    final budgetRatio = displayGroup.monthlyBudgetUzs > 0
        ? (displayGroup.totalSpentUzs / displayGroup.monthlyBudgetUzs)
            .clamp(0.0, 1.0)
        : 0.0;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final balanceColor = userNetBalanceUzs > 0
        ? (isDark ? Colors.green.shade200 : Colors.green.shade700)
        : userNetBalanceUzs < 0
            ? colorScheme.error
            : colorScheme.onSurface;

    final moduleLinks = [
      _ModuleLink(
        title: 'Expenses',
        subtitle: 'Track shared bills',
        icon: Icons.receipt_long_outlined,
        path: '/groups/$groupId/expenses',
      ),
      _ModuleLink(
        title: 'Balances',
        subtitle: 'Roommate net totals',
        icon: Icons.balance_outlined,
        path: '/groups/$groupId/balances',
      ),
      _ModuleLink(
        title: 'Settle Up',
        subtitle: 'Pairwise debts',
        icon: Icons.handshake_outlined,
        path: '/groups/$groupId/settle-up',
      ),
      _ModuleLink(
        title: 'Repayments',
        subtitle: 'Payment history',
        icon: Icons.payments_outlined,
        path: '/groups/$groupId/repayments',
      ),
      _ModuleLink(
        title: 'Roommates',
        subtitle: '${displayGroup.memberCount} members',
        icon: Icons.group_outlined,
        path: '/groups/$groupId/members',
      ),
      _ModuleLink(
        title: 'Categories',
        subtitle: 'Filter by type',
        icon: Icons.category_outlined,
        path: '/groups/$groupId/categories',
      ),
      _ModuleLink(
        title: 'Monthly Budget',
        subtitle: 'Target progress',
        icon: Icons.pie_chart_outline,
        path: '/groups/$groupId/budget',
      ),
      _ModuleLink(
        title: 'Activity Log',
        subtitle: 'Group audit feed',
        icon: Icons.history_rounded,
        path: '/groups/$groupId/activity',
      ),
      _ModuleLink(
        title: 'Templates',
        subtitle: 'Quick bills',
        icon: Icons.playlist_add_outlined,
        path: '/groups/$groupId/templates',
      ),
      _ModuleLink(
        title: 'Checklist',
        subtitle: 'Shared to-buy list',
        icon: Icons.checklist_outlined,
        path: '/groups/$groupId/checklist',
      ),
      _ModuleLink(
        title: 'AI Assistant',
        subtitle: 'Parser & advisor',
        icon: Icons.auto_awesome_outlined,
        path: '/groups/$groupId/ai',
      ),
      const _ModuleLink(
        title: 'Converter',
        subtitle: 'USD/EUR to UZS',
        icon: Icons.currency_exchange,
        path: '/currency-converter',
        usePush: true,
      ),
    ];

    final visibleExpenses = recentExpenses.take(3).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(displayGroup.name),
        centerTitle: true,
        actions: [
          if (onRefresh != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: onRefresh,
            ),
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Activity Log',
            onPressed: () =>
                _navigate(context, '/groups/$groupId/activity'),
          ),
          if (isOwner)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit Group',
              onPressed: () => _navigate(context, '/groups/$groupId/edit'),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayGroup.flatNumber.isNotEmpty
                          ? '${displayGroup.flatNumber} • ${displayGroup.memberCount} roommates'
                          : '${displayGroup.memberCount} roommates',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (displayGroup.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(displayGroup.description),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      'Total Spent',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      _formatUzs(displayGroup.totalSpentUzs),
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: budgetRatio,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Monthly budget: ${_formatUzs(displayGroup.monthlyBudgetUzs)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Divider(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Your Net Balance'),
                        Text(
                          _formatSignedUzs(userNetBalanceUzs),
                          style: TextStyle(
                            color: balanceColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    if (displayGroup.inviteCode.isNotEmpty) ...[
                      const Divider(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Invite code: ${displayGroup.inviteCode}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            tooltip: 'Copy invite code',
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: displayGroup.inviteCode),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Invite code copied'),
                                ),
                              );
                            },
                          ),
                          if (isOwner && onAddMemberByUsername != null)
                            TextButton.icon(
                              onPressed: onAddMemberByUsername,
                              icon: const Icon(
                                Icons.person_add_alt_1,
                                size: 18,
                              ),
                              label: const Text('Add by username'),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () =>
                        _navigate(context, '/groups/$groupId/expenses/add'),
                    icon: const Icon(Icons.add_card_outlined),
                    label: const Text('Add Expense'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _navigate(context, '/groups/$groupId/settle-up'),
                    icon: const Icon(Icons.handshake_outlined),
                    label: const Text('Settle Up'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Modules',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: moduleLinks.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.05,
              ),
              itemBuilder: (context, index) {
                final item = moduleLinks[index];
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () =>
                        _navigate(context, item.path, push: item.usePush),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Icon(item.icon, color: colorScheme.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  item.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Expenses',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () =>
                      _navigate(context, '/groups/$groupId/expenses'),
                  child: const Text('See All'),
                ),
              ],
            ),
            if (visibleExpenses.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Text('No expenses recorded yet'),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () =>
                            _navigate(context, '/groups/$groupId/expenses/add'),
                        icon: const Icon(Icons.add),
                        label: const Text('Record First Expense'),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final expense in visibleExpenses)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.receipt_outlined),
                    title: Text(expense.title),
                    subtitle: Text(expense.category.name),
                    trailing: Text(
                      _formatUzs(expense.amountUzs),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () => _navigate(
                      context,
                      '/groups/$groupId/expenses/${expense.id}',
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _ModuleLink {
  final String title;
  final String subtitle;
  final IconData icon;
  final String path;
  final bool usePush;

  const _ModuleLink({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.path,
    this.usePush = false,
  });
}
