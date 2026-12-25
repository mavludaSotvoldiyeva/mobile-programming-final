# Screens Directory (`lib/ui/screens/`)

## 1. Responsibility : 

This directory contains the app's 36 screens for authentication, group and roommate management, shared UZS expense tracking, debt settlement, currency tools, expense templates, AI assistance, and shopping checklists. The router and screens coordinate presentation with Riverpod state and callbacks.

## 2. Files in this Directory

- `welcome_splash_screen.dart`: Introduces SplitSplit and provides the welcome flow.
- `auth_screen.dart`: Provides sign-in and account-creation UI when backend authentication is enabled.
- `my_groups_list_screen.dart`: Lists active groups and monthly spending totals, with join and sign-out actions when signed in.
- `create_group_screen.dart`: Validated form to create an apartment group.
- `edit_group_screen.dart`: Validated form to update group details and its UZS budget.
- `group_dashboard_screen.dart`: Group hub showing balances, recent expenses, and navigation.
- `group_archive_screen.dart`: Lists archived groups with restore and permanent-delete actions.
- `group_activity_log_screen.dart`: Displays a chronological feed of group events.
- `expense_list_screen.dart`: Lists group expenses in UZS with sorting options.
- `add_expense_screen.dart`: Validated form to record an expense and choose split participants.
- `edit_expense_screen.dart`: Pre-filled form to edit an expense.
- `expense_detail_screen.dart`: Shows an expense's equal-split breakdown and edit/delete actions.
- `expense_category_screen.dart`: Filters group expenses by household category and shows subtotals.
- `expense_search_screen.dart`: Searches expenses by keyword and minimum UZS amount.
- `monthly_budget_screen.dart`: Compares group spending with its monthly budget.
- `balances_overview_screen.dart`: Displays each roommate's net balance (+to receive / -owed).
- `settle_up_list_screen.dart`: Lists simplified pairwise debts between roommates.
- `record_repayment_screen.dart`: Form to record a cash or Click/Payme repayment.
- `repayment_history_screen.dart`: Lists recorded repayments.
- `repayment_detail_screen.dart`: Shows a repayment receipt and, when allowed, a revert action.
- `member_balance_ledger_screen.dart`: Shows an individual roommate's UZS ledger.
- `export_settlement_screen.dart`: Creates a copyable settlement summary for sharing.
- `members_list_screen.dart`: Lists the roommates in a group and provides member actions.
- `add_member_screen.dart`: Form to add a roommate in the local/demo flow.
- `member_profile_screen.dart`: Shows roommate details and ledger access.
- `edit_member_screen.dart`: Form to update roommate information.
- `currency_rates_api_screen.dart`: Displays live UZS exchange rates from the CBU REST API.
- `currency_converter_screen.dart`: Converts foreign-currency amounts to UZS using live rates.
- `expense_templates_api_screen.dart`: Fetches common expense templates from a REST API.
- `ai_assistant_hub_screen.dart`: Navigation hub for the AI tools.
- `ai_telegram_parser_screen.dart`: Parses Telegram expense text into structured data using Gemini AI.
- `ai_budget_advisor_screen.dart`: Generates budget-saving suggestions using Gemini AI.
- `ai_saved_insights_screen.dart`: Displays locally saved AI reports and parsed expenses.
- `shopping_checklist_screen.dart`: Provides a shared shopping list with one-tap conversion to an expense.
- `app_settings_screen.dart`: Manages app preferences and demo-data reset.
- `about_and_guide_screen.dart`: Explains equal-split math and credits.

## 3. Main Logic and Data Flow

`lib/app_router.dart` maps routes and path parameters (for example, `groupId` and `expenseId`) to screens. The router often reads Riverpod providers and passes screen data and callbacks; some screens also interact with providers directly. Forms validate user input where applicable. Screens reuse presentation and formatting helpers from `lib/ui/widgets/`.

Backend setup is conditional: `lib/main.dart` initializes Supabase and installs Supabase-backed provider overrides when configuration is present. In that mode, authentication state, route redirects, group membership, and shared group data use the backend. Without Supabase configuration, the app follows its local/demo data path. Not all app data is server-backed; settings, the shopping checklist, and saved AI insights are local.

When signed in, group owners can invite members by username; users can join using a group invite code. Ownership and membership actions are also subject to authorization checks in the app and backend.

## 4. Dependencies (Uses / Used By)

- **Uses:** Models and providers from `lib/models/` and `lib/state/`, reusable components from `lib/ui/widgets/`, Flutter, Riverpod, and (for navigation) `go_router`.
- **Backend integration:** Supabase setup and provider overrides are configured in `lib/main.dart`; backend/auth behavior is coordinated through the data and state layers rather than being implemented uniformly by each screen.
- **Used by:** `lib/app_router.dart`, which builds screens for their corresponding routes.
