import 'package:flutter/material.dart';
import '../../models/expense.dart';
import 'uzs_format.dart';

class ExpenseListTile extends StatelessWidget {
  final Expense expense;
  final VoidCallback? onTap;

  const ExpenseListTile({
    super.key,
    required this.expense,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final categoryLabel = expense.category.name[0].toUpperCase() +
        expense.category.name.substring(1);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          child: Text(categoryLabel[0]),
        ),
        title: Text(
          expense.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('$categoryLabel • Split ${expense.sharedWith.length} ways'),
        trailing: Text(
          formatUzs(expense.amountUzs),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
      ),
    );
  }
}