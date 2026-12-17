# Screens Directory (`lib/ui/screens/`)

## 1. Responsibility
This directory houses all 35 single-purpose `Scaffold` screens of SplitSplit: group management, shared UZS expense tracking, debt settlement, roommate management, REST API currency/template tools, and Cloud AI helpers.

## 2. Files in this Directory
- `welcome_splash_screen.dart`: Onboarding screen introducing SplitSplit UZS tracking.
- `my_groups_list_screen.dart`: Lists active apartment groups and monthly spending totals.
- `create_group_screen.dart`: Validated form to create a new apartment group.
- `edit_group_screen.dart`: Validated form to update an existing group's details and UZS budget.
- `group_dashboard_screen.dart`: Central hub for an apartment group showing balances and navigation cards.
- `group_archive_screen.dart`: Lists archived groups with restore and permanent delete actions.
- `group_activity_log_screen.dart`: Chronological feed of group events and updates.
- `expense_list_screen.dart`: Scrollable list of group expenses in UZS with sorting options.
- `add_expense_screen.dart`: Validated form to record a new UZS expense and select split participants.
- `edit_expense_screen.dart`: Pre-filled validated form to edit an existing expense.
- `expense_detail_screen.dart`: Detailed per-person equal-split breakdown with edit and delete actions.
- `expense_category_screen.dart`: Filters group expenses by household category with UZS subtotals.
- `expense_search_screen.dart`: Searches expenses by keyword and minimum UZS amount.
- `monthly_budget_screen.dart`: Compares total group UZS spending against the monthly budget target.
- `balances_overview_screen.dart`: Displays net UZS balances (+to receive / -owed) per roommate.
- `settle_up_list_screen.dart`: Lists simplified pairwise debts between roommates.
- `record_repayment_screen.dart`: Validated form to log a cash or Click/Payme repayment.
- `repayment_history_screen.dart`: Chronological list of recorded repayments in the group.
- `repayment_detail_screen.dart`: Detailed receipt view for a single repayment with revert option.
- `member_balance_ledger_screen.dart`: Personal UZS ledger for an individual roommate.
- `export_settlement_screen.dart`: Generates a copyable settlement summary for Telegram.
- `members_list_screen.dart`: Lists all roommates in the apartment group.
- `add_member_screen.dart`: Validated form to add a new roommate.
- `member_profile_screen.dart`: Displays roommate contact details and ledger link.
- `edit_member_screen.dart`: Validated form to update roommate info.
- `currency_rates_api_screen.dart`: Displays live UZS exchange rates from the CBU REST API.
- `currency_converter_screen.dart`: Converts foreign currency amounts into UZS using live rates.
- `expense_templates_api_screen.dart`: Fetches common student expense templates from a REST API.
- `ai_assistant_hub_screen.dart`: Navigation hub for SplitSplit Cloud AI tools.
- `ai_telegram_parser_screen.dart`: Parses raw Telegram expense messages into structured UZS data via Gemini AI.
- `ai_budget_advisor_screen.dart`: Generates student budget-saving tips via Gemini AI.
- `ai_saved_insights_screen.dart`: Lists locally saved AI reports and parsed expenses.
- `shopping_checklist_screen.dart`: Shared apartment to-buy list with one-tap conversion to an expense.
- `app_settings_screen.dart`: Manages persisted user preferences and demo data reset.
- `about_and_guide_screen.dart`: Explains equal-split math and Team Winx credits.

## 3. Main Logic / Flow
Each screen receives route parameters (such as `groupId` or `expenseId`) from `GoRouter`, validates user input via `FormState`, and delegates state mutations to Riverpod Notifiers while rendering shared components from `lib/ui/widgets/`.

## 4. Dependencies (Uses / Used By)
- **Uses:** `lib/models/`, `lib/state/`, `lib/ui/widgets/`, `flutter_riverpod`, and `go_router`.
- **Used By:** `lib/app_router.dart` (which instantiates each screen inside its corresponding `GoRoute`).
