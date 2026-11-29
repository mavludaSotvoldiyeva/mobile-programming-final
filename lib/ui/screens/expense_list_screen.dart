import 'package:flutter/material.dart';

import '../../models/expense.dart';

class ExpenseListScreen extends StatefulWidget {
  static const String routePath = '/groups/:groupId/expenses';

  final String groupId;
  final List<Expense> expenses;
  final VoidCallback? onAddExpense;
  final ValueChanged<Expense>? onExpenseTap;

  const ExpenseListScreen({
    super.key,
    required this.groupId,
    this.expenses = const [],
    this.onAddExpense,
    this.onExpenseTap,
  });

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  bool sortByAmount = false;

  IconData categoryIcon(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.groceries:
        return Icons.shopping_cart_outlined;
      case ExpenseCategory.utilities:
        return Icons.bolt;
      case ExpenseCategory.internet:
        return Icons.wifi;
      case ExpenseCategory.cleaning:
        return Icons.cleaning_services_outlined;
      case ExpenseCategory.rent:
        return Icons.home_outlined;
    }
  }

  String formatAmount(int amount) {
    return '${amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (match) => '${match[1]},')} UZS';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final expenses = widget.expenses
        .where((expense) => expense.groupId == widget.groupId)
        .toList();

    if (sortByAmount) {
      expenses.sort((a, b) => b.amountUzs.compareTo(a.amountUzs));
    } else {
      expenses.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    final total = expenses.fold<int>(
      0,
      (sum, expense) => sum + expense.amountUzs,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Expenses'), centerTitle: true),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Text('Total expenses'),
                      const SizedBox(height: 8),
                      Text(
                        formatAmount(total),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text('${expenses.length} expenses'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'All expenses',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  DropdownButton<bool>(
                    value: sortByAmount,
                    items: const [
                      DropdownMenuItem(value: false, child: Text('Newest')),
                      DropdownMenuItem(
                        value: true,
                        child: Text('Highest amount'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        sortByAmount = value ?? false;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: expenses.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.receipt_long_outlined, size: 64),
                            SizedBox(height: 12),
                            Text('No expenses yet'),
                            Text('Add your first shared expense'),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: expenses.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final expense = expenses[index];

                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: colorScheme.primaryContainer,
                                child: Icon(categoryIcon(expense.category)),
                              ),
                              title: Text(expense.title),
                              subtitle: Text(expense.category.name),
                              trailing: Text(
                                formatAmount(expense.amountUzs),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onTap: widget.onExpenseTap == null
                                  ? null
                                  : () => widget.onExpenseTap!(expense),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onAddExpense,
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
    );
  }
}
