import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/currency_api_service.dart';
import '../models/expense.dart';
import '../models/roommate.dart';

/// Single shared REST client. Tests override this with a fake service.
final currencyApiServiceProvider = Provider<CurrencyApiService>(
  (ref) => CurrencyApiService(),
);

/// Loads live UZS exchange rates. The UI reads it as AsyncValue:
/// loading -> spinner, error -> Error card + Retry, data -> rate list.
/// Owned by Member 4 (Dilnavoz Sultonova).
class CurrencyRatesNotifier extends AsyncNotifier<List<CurrencyRate>> {
  @override
  Future<List<CurrencyRate>> build() {
    return ref.watch(currencyApiServiceProvider).fetchRates();
  }
}

final currencyRatesProvider =
    AsyncNotifierProvider<CurrencyRatesNotifier, List<CurrencyRate>>(
  CurrencyRatesNotifier.new,
  // No automatic retries: the user decides with the Retry button.
  retry: (retryCount, error) => null,
);

/// Loads cloud expense templates with the same Loading/Error/Empty flow.
class ExpenseTemplatesNotifier extends AsyncNotifier<List<ExpenseTemplate>> {
  @override
  Future<List<ExpenseTemplate>> build() {
    return ref.watch(currencyApiServiceProvider).fetchTemplates();
  }
}

final expenseTemplatesProvider =
    AsyncNotifierProvider<ExpenseTemplatesNotifier, List<ExpenseTemplate>>(
  ExpenseTemplatesNotifier.new,
  retry: (retryCount, error) => null,
);

/// Converts a foreign [amount] into whole UZS using [rate].
/// Example: 100 USD at 12,185.77 -> 1,218,577 UZS.
int convertToUzs(double amount, CurrencyRate rate) {
  return (amount * rate.uzsPerUnit).round();
}

/// Converts whole [amountUzs] into the foreign currency of [rate].
double convertFromUzs(int amountUzs, CurrencyRate rate) {
  if (rate.uzsPerUnit == 0) return 0;
  return amountUzs / rate.uzsPerUnit;
}

/// Maps a template category name ("internet") to [ExpenseCategory].
ExpenseCategory categoryFromName(String name) {
  for (final category in ExpenseCategory.values) {
    if (category.name == name.toLowerCase()) return category;
  }
  return ExpenseCategory.groceries;
}

/// Builds a real [Expense] from a template, split equally among
/// [roommateIds] and paid by [payerId].
Expense expenseFromTemplate({
  required ExpenseTemplate template,
  required String groupId,
  required String payerId,
  required List<String> roommateIds,
}) {
  return Expense(
    id: 'exp-${DateTime.now().microsecondsSinceEpoch}',
    groupId: groupId,
    title: template.title,
    amountUzs: template.amountUzs,
    category: categoryFromName(template.category),
    paidBy: payerId,
    sharedWith: roommateIds,
    createdAt: DateTime.now(),
  );
}
