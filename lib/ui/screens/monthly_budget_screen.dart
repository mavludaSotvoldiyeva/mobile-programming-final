import 'package:flutter/material.dart';
import '../../models/expense.dart';
import '../../models/group.dart';
import '../widgets/uzs_format.dart';

class MonthlyBudgetScreen extends StatelessWidget {
  final String groupId;
  final Group? group;
  final List<Expense> expenses;

  const MonthlyBudgetScreen({
    super.key,
    required this.groupId,
    required this.group,
    required this.expenses,
  });

  @override
  Widget build(BuildContext context) {
    final totalSpent = expenses.fold<int>(0, (sum, e) => sum + e.amountUzs);
    final target = (group != null && group!.monthlyBudgetUzs > 0)
        ? group!.monthlyBudgetUzs
        : 2000000;
    final progress = (totalSpent / target).clamp(0.0, 1.0);
    final remaining = target - totalSpent;

    return Scaffold(
      appBar: AppBar(title: const Text('Monthly UZS Budget')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              group?.name ?? 'Apartment Group',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            LinearProgressIndicator(
              value: progress,
              minHeight: 14,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Monthly Target:'),
                        Text(
                          formatUzs(target),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Spent:'),
                        Text(
                          formatUzs(totalSpent),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Remaining:'),
                        Text(
                          formatUzs(remaining),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: remaining >= 0 ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}