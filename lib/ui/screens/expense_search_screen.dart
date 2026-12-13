import 'package:flutter/material.dart';
import '../../models/expense.dart';
import '../widgets/expense_list_tile.dart';

class ExpenseSearchScreen extends StatefulWidget {
  final String groupId;
  final List<Expense> expenses;
  final ValueChanged<Expense> onExpenseTap;

  const ExpenseSearchScreen({
    super.key,
    required this.groupId,
    required this.expenses,
    required this.onExpenseTap,
  });

  @override
  State<ExpenseSearchScreen> createState() => _ExpenseSearchScreenState();
}

class _ExpenseSearchScreenState extends State<ExpenseSearchScreen> {
  String _query = '';
  int _minAmount = 0;

  @override
  Widget build(BuildContext context) {
    final filtered = widget.expenses.where((e) {
      final matchesQuery = e.title.toLowerCase().contains(_query.toLowerCase());
      final matchesMin = e.amountUzs >= _minAmount;
      return matchesQuery && matchesMin;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Search Expenses')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Search by keyword',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (val) => setState(() => _query = val),
            ),
            const SizedBox(height: 12),
            TextField(
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Minimum amount (UZS)',
                prefixIcon: Icon(Icons.filter_alt),
                border: OutlineInputBorder(),
              ),
              onChanged: (val) => setState(() => _minAmount = int.tryParse(val) ?? 0),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('No matching expenses found.'))
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final exp = filtered[index];
                        return ExpenseListTile(
                          expense: exp,
                          onTap: () => widget.onExpenseTap(exp),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}