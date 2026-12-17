# lib/state/

## 1. Responsibility

This folder holds all Riverpod 3 state and business logic of SplitSplit: the
Notifiers that own each module's data, the pure calculation functions (equal
split, balances, debts, currency conversion) and the async states of the REST
API and AI calls. Screens only watch these providers and call their methods;
no calculation lives in a widget.

## 2. Files in this Directory

- `group_provider.dart` - **provider** (Member 1). `GroupNotifier` keeps a
  `GroupState` (groups, activity log, search text): create, edit, archive,
  restore, delete and search groups, saved through `GroupStorageService`.
- `expense_provider.dart` - **provider** (Member 2). `ExpenseNotifier` adds,
  edits and deletes expenses, filters them by group and category and sums a
  group's spending, saved through `ExpenseStorageService`.
- `balance_provider.dart` - **provider + split math** (Member 3). Pure functions
  `allocateEqualShares`, `calculateBalances`, `calculatePairwiseDebts` and
  `debtBetween`; `BalanceNotifier` holds the recorded repayments, rejects a
  repayment larger than the real debt, and saves through `RepaymentStorageService`.
- `member_api_provider.dart` - **providers** (Member 4). `MemberNotifier` for
  roommate add / edit / remove (saved through `MemberStorageService`),
  `CurrencyRatesNotifier` and `ExpenseTemplatesNotifier` (AsyncNotifiers for the
  REST API), plus helpers `convertToUzs`, `convertFromUzs` and `expenseFromTemplate`.
- `ai_settings_provider.dart` - **providers** (Member 5). `AiParserNotifier` and
  `AiAdvisorNotifier` (Gemini calls), `AiInsightsNotifier`, `ChecklistNotifier`,
  `AppSettingsNotifier` and `SplitGuideNotifier`, all persisted through
  `AiLocalStorage` where needed.

## 3. Main Logic / Flow

**Local data (Notifier):** `build()` returns the starting list (demo data or
empty) and starts loading the saved JSON from a storage service. When loading
finishes, `state` is replaced and every watching screen rebuilds. Each user
action (add, edit, delete) sets a new immutable `state` and saves the whole
list again, so data survives an app restart.

**Network data (AsyncNotifier):** `build()` calls the REST or Gemini service and
Riverpod wraps the result in `AsyncValue`: loading, error or data. Screens show
these with `AsyncStateView` (REST screens) or the AI state widgets. The Retry
button calls `ref.invalidate(...)`, which runs `build()` again; the Telegram
parser and Budget Advisor retry by sending the same request again.

**Balances (Member 3):** balances and debts are never stored. Screens combine
expenses, roommates and `balanceProvider`'s repayments, then call
`calculateBalances` / `calculatePairwiseDebts`. Example: 200,000 UZS shared by
4 roommates gives each a 50,000 UZS share, so the payer is +150,000 UZS and the
others are -50,000 UZS. A 50,000 UZS repayment then brings that debt to 0.

**Services as providers:** every storage or API service is exposed through a
plain `Provider` (`repaymentStorageProvider`, `memberStorageProvider`,
`currencyApiServiceProvider`, ...), so tests can override it with a fake.

## 4. Dependencies (Uses / Used By)

- **Uses:** `lib/models/` (data classes), `lib/data/` (storage, REST and Gemini
  services) and the package `flutter_riverpod`.
- **Used by:** `lib/app_router.dart` and `lib/ui/screens/` (they `ref.watch`
  providers and call Notifier methods) and `test/` (unit tests of the Notifiers
  and the balance math).
