import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:split_split/models/expense.dart';
import 'package:split_split/models/roommate.dart';
import 'package:split_split/state/expense_provider.dart';
import 'package:split_split/ui/screens/add_expense_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('adding an expense updates total group spent in UZS', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(expenseProvider.notifier);
    final initialTotal = notifier.totalSpentForGroup('chilonzor-flat-42');

    await notifier.addExpense(
      Expense(
        id: 'exp-3',
        groupId: 'chilonzor-flat-42',
        title: 'Cleaning Supplies',
        amountUzs: 80000,
        category: ExpenseCategory.cleaning,
        paidBy: 'member-2',
        sharedWith: const ['member-1', 'member-2', 'member-3', 'member-4'],
        createdAt: DateTime(2026, 12, 16),
      ),
    );

    final updatedTotal = notifier.totalSpentForGroup('chilonzor-flat-42');
    expect(updatedTotal, initialTotal + 80000);
  });

  test('filtering expenses by category returns only matching items', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(expenseProvider.notifier);
    final groceries = notifier.byCategory(
      'chilonzor-flat-42',
      ExpenseCategory.groceries,
    );

    expect(groceries.length, 1);
    expect(groceries.first.title, 'Weekly Bazaar Groceries');
  });

  testWidgets('AddExpenseScreen shows validation error when submitted empty',
      (WidgetTester tester) async {
    var wasAdded = false;
    const roommates = [
      Roommate(
        id: 'member-1',
        groupId: 'chilonzor-flat-42',
        name: 'Komil',
      ),
      Roommate(
        id: 'member-2',
        groupId: 'chilonzor-flat-42',
        name: 'Mavluda',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: AddExpenseScreen(
          groupId: 'chilonzor-flat-42',
          roommates: roommates,
          onExpenseAdded: (_) {
            wasAdded = true;
          },
        ),
      ),
    );

    final submitButton = find.bySubtype<ButtonStyleButton>().last;
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(wasAdded, isFalse);
    expect(find.byType(AddExpenseScreen), findsOneWidget);
  });
}