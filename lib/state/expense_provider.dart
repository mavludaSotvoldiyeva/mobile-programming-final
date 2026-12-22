import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/expense_storage_service.dart';
import '../models/expense.dart';

final expenseStorageServiceProvider = Provider<ExpenseStorageService>((ref) {
  return ExpenseStorageService();
});

class ExpenseNotifier extends Notifier<List<Expense>> {
  @override
  List<Expense> build() {
    _initFromStorage();
    return _defaultSeedExpenses();
  }

  List<Expense> _defaultSeedExpenses() {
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

  Future<void> _initFromStorage() async {
    try {
      final storage = ref.read(expenseStorageServiceProvider);
      final saved = await storage.loadExpenses();
      if (!ref.mounted) return;
      if (saved.isNotEmpty) {
        state = saved;
      } else {
        await storage.saveExpenses(state);
      }
    } catch (_) {
      // Keep current in-memory expenses if storage is unavailable (e.g. tests).
    }
  }

  Future<void> addExpense(Expense expense) async {
    state = [expense, ...state];
    await ref.read(expenseStorageServiceProvider).saveExpenses(state);
  }

  Future<void> updateExpense(Expense updated) async {
    state = [
      for (final e in state)
        if (e.id == updated.id) updated else e
    ];
    await ref.read(expenseStorageServiceProvider).saveExpenses(state);
  }

  Future<void> deleteExpense(String id) async {
    state = state.where((e) => e.id != id).toList();
    await ref.read(expenseStorageServiceProvider).saveExpenses(state);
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