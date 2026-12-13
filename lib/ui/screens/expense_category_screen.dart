import 'package:flutter/material.dart';
import '../../models/expense.dart';
import '../widgets/expense_list_tile.dart';
import '../widgets/uzs_format.dart';

class ExpenseCategoryScreen extends StatefulWidget {
  final String groupId;
  final List<Expense> expenses;
  final ValueChanged<Expense> onExpenseTap;

  const ExpenseCategoryScreen({
    super.key,
    required this.groupId,
    required this.expenses,
    required this.onExpenseTap,
  });

  @override
  State<ExpenseCategoryScreen> createState() => _ExpenseCategoryScreenState();
}

class _ExpenseCategoryScreenState extends State<ExpenseCategoryScreen> {
  ExpenseCategory? _selectedCategory;

  String _formatCategory(ExpenseCategory cat) {
    return cat.name[0].toUpperCase() + cat.name.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _selectedCategory == null
        ? widget.expenses
        : widget.expenses
            .where((e) => e.category == _selectedCategory)
            .toList();
    final subtotal = filtered.fold<int>(0, (sum, e) => sum + e.amountUzs);

    return Scaffold(
      appBar: AppBar(title: const Text('Expenses by Category')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _selectedCategory == null,
                    onSelected: (_) => setState(() => _selectedCategory = null),
                  ),
                ),
                ...ExpenseCategory.values.map((cat) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_formatCategory(cat)),
                      selected: _selectedCategory == cat,
                      onSelected: (_) => setState(() => _selectedCategory = cat),
                    ),
                  );
                }),
              ],
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ListTile(
              title: Text(
                '${_selectedCategory == null ? 'All' : _formatCategory(_selectedCategory!)} Subtotal',
              ),
              trailing: Text(
                formatUzs(subtotal),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No expenses in this category.'))
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return ExpenseListTile(
                        expense: item,
                        onTap: () => widget.onExpenseTap(item),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}