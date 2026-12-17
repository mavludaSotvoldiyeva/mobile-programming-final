# lib/models/

## 1. Responsibility

This folder holds the plain Dart data classes of SplitSplit: groups, roommates,
expenses, repayments and the AI / settings records. Each model only describes
data and converts it to and from JSON; it has no UI, no Riverpod state and no
network or storage code.

## 2. Files in this Directory

- `group.dart` - **models** (Member 1). `Group` (apartment group with name, flat
  number, monthly UZS budget, archived flag) and `ActivityLogItem` (one entry of
  the group's activity feed, e.g. "expense added").
- `expense.dart` - **model** (Member 2). `Expense` (title, amount in UZS, payer,
  roommates who share it, date) and the `ExpenseCategory` enum (groceries,
  utilities, internet, cleaning, rent).
- `repayment.dart` - **models** (Member 3). `Repayment` (money one roommate paid
  back to another outside the app, with a Cash / Click / Payme note),
  `BalanceSummary` (one roommate's paid, share, sent and received totals and their
  `netBalanceUzs`) and `PairwiseDebt` ("B owes A 50,000 UZS").
- `roommate.dart` - **models** (Member 4). `Roommate` (name, Telegram username,
  room note), `CurrencyRate` (one CBU exchange rate in UZS) and `ExpenseTemplate`
  (a common household expense from the templates REST API).
- `ai_suggestion.dart` - **models** (Member 5). `AiParsedExpense` and
  `AiBudgetReport` (Gemini results), `AiInsight` (a saved AI result),
  `ChecklistItem` (shopping list row), `AppSettings` (name, theme, Gemini key),
  `AdvisorExpense` / `AdvisorInput` (what the Budget Advisor sends to Gemini) and
  `SplitGuide` (the 200,000 UZS / 4 = 50,000 UZS calculator on the About screen).

## 3. Main Logic / Flow

- **Immutable:** every field is `final`. To change a model, code creates a new
  object, usually with `copyWith`, and the Notifier replaces its state with it.
- **JSON:** each stored model has `toJson()` (object to `Map`) and
  `factory fromJson()` (`Map` back to object). Services in `lib/data/` use these
  with `jsonEncode` / `jsonDecode` to save data in `shared_preferences` and to read
  the CBU, templates and Gemini API responses.
- **Money is whole UZS:** expense, repayment, budget and template amounts are
  `int` soums, so there are no rounding errors. Only `CurrencyRate.rateUzs` is a
  `double`, because CBU sends rates like 12185.77. `Repayment` checks its own data: the amount must be above 0, a roommate
  cannot repay themselves, and a fractional saved amount throws `FormatException`.
- **Derived, never stored:** `BalanceSummary` and `PairwiseDebt` are calculated
  by `lib/state/balance_provider.dart` from expenses and repayments every time.
  They have no `toJson`, so a balance can never be saved out of sync.

Flow: a screen builds a model from form input -> a Notifier in `lib/state/` adds
it to its list -> a storage service turns the list into JSON -> on the next app
start the JSON is read back with `fromJson`.

## 4. Dependencies (Uses / Used By)

- **Uses:** only the Dart core library. `ai_suggestion.dart` also imports
  `ThemeMode` from `package:flutter/material.dart`. No other app folder is
  imported, so models sit at the bottom of the architecture.
- **Used by:** `lib/data/` (JSON storage and API services), `lib/state/`
  (Notifiers and balance math), `lib/ui/screens/` and `lib/ui/widgets/` (to show
  the data), `lib/app_router.dart` and `test/`.
