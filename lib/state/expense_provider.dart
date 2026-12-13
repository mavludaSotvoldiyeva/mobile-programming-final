import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/expense.dart';

class ExpenseNotifier extends Notifier<List<Expense>> {
  @override
  List<Expense> build() {
    return [
      Expense(
        id: 'exp-1',
        groupId: 'chilonzor-flat-42',
        title: 'Weekly Bazaar Groceries',
        amountUzs: 200000,
        category: ExpenseCategory.groceries,
        paidBy: 'member-1',
        sharedWith: const ['member-1', 'member-2', 'member-3', 'member-4'],
        createdAt: DateTime(2026, 11, 20),
      ),
      Expense(
        id: 'exp-2',
        groupId: 'chilonzor-flat-42',
        title: 'Uztelecom Fiber Internet',
        amountUzs: 120000,
        category: ExpenseCategory.internet,
        paidBy: 'member-2',
        sharedWith: const ['member-1', 'member-2', 'member-3', 'member-4'],
        createdAt: DateTime(2026, 11, 18),
      ),
    ];
  }

  void addExpense(Expense expense) {
    state = [expense, ...state];
  }

  void updateExpense(Expense updated) {
    state = [
      for (final e in state)
        if (e.id == updated.id) updated else e
    ];
  }

  void deleteExpense(String id) {
    state = state.where((e) => e.id != id).toList();
  }

  List<Expense> byGroup(String groupId) {
    return state.where((e) => e.groupId == groupId).toList();
  }

  List<Expense> byCategory(String groupId, ExpenseCategory? category) {
    final groupExpenses = byGroup(groupId);
    if (category == null) return groupExpenses;
    return groupExpenses.where((e) => e.category == category).toList();
  }

  int totalSpentForGroup(String groupId) {
    return byGroup(groupId).fold(0, (sum, e) => sum + e.amountUzs);
  }
}

final expenseProvider = NotifierProvider<ExpenseNotifier, List<Expense>>(
  ExpenseNotifier.new,
);