# SplitSplit (`lib/`)

**SplitSplit** is a Flutter app for roommates sharing an apartment to track household expenses in **Uzbek soums (UZS)**, calculate equal-split balances, and keep repayments clear across accounts.

## Features

- **Accounts & persistent login:** Sign up / sign in with email, username, and password via Supabase Auth. Sessions persist across app restarts.
- **Apartment groups & ownership:** Create shared flats with a monthly UZS budget, archive/restore groups, and track group activity. The creator is the group owner.
- **Joining & inviting:** Every group gets a random 6-character invite code so roommates can join on their own. Group owners can also add registered users by `@username`.
- **Shared expenses & budgets:** Add, edit, delete, search, and categorize expenses in UZS, view monthly spending against the budget, and quick-add from cloud templates.
- **Balances & personal settle-up:** Net balances and pairwise debts are calculated dynamically from expenses and repayments. Every member can view all group expenses, while **Settle Up** shows only what the signed-in user personally owes, **Record Repayment** locks the payer to the signed-in user, and **Repayment History** shows only repayments involving them.
- **Extra tools:** Live CBU exchange rates (`cbu.uz`), currency converter, shared shopping checklist, Telegram settlement export, and Google Gemini helpers (message parser and budget advisor).

## Structure

```text
lib/
├── main.dart               # App entry point, optional Supabase init, ProviderScope overrides
├── app_router.dart         # GoRouter route tree, auth redirects, provider-to-screen wiring
├── models/                 # Immutable data models with toJson() / fromJson()
├── data/
│   ├── *_storage_service.dart  # Local shared_preferences JSON storage
│   ├── currency_api_service.dart # CBU exchange rates & expense templates REST client
│   ├── gemini_ai_service.dart    # Gemini API client & local AI/settings storage
│   └── supabase/           # Supabase config, BackendClient, and diff-sync storage adapters
├── state/                  # Riverpod Notifiers / AsyncNotifiers & split/balance calculations
└── ui/
    ├── screens/            # Material 3 screens (auth, groups, expenses, balances, AI, tools)
    └── widgets/            # Shared UI components (formatting, badges, async/error states)
```

## How Data & Sync Work

- **State & UI:** Screens are connected to Riverpod providers in `lib/state/` (either wired through `app_router.dart` or directly via `ConsumerWidget`). Updating a provider rebuilds every screen watching it.
- **Derived balances:** Balances and debts are never stored separately — `balance_provider.dart` computes them directly from the group's expenses and repayments.
- **Supabase mode (default when configured):** `main.dart` overrides the four local storage providers (`groupStorageProvider`, `memberStorageProvider`, `expenseStorageServiceProvider`, `repaymentStorageProvider`) with adapters in `lib/data/supabase/`.
  - Auth, profile creation, invite-code joining, owner-only `@username` invites, Row Level Security (RLS), and Realtime table updates are backed by `supabase/schema.sql`.
  - Storage adapters sync diffs using known IDs so concurrent updates from other roommates aren't overwritten.
  - Settings, shopping checklist, and saved AI insights remain stored locally in `shared_preferences`.
- **Offline fallback:** When Supabase URL/key are empty (e.g., unit tests or local runs without backend config), the app falls back to local `shared_preferences` and demo data.

## How to Run

1. **Install dependencies:**
   ```bash
   flutter pub get
   ```

2. **Connect Supabase (for multi-user mode):**
   - Run `supabase/schema.sql` in your Supabase project's **SQL Editor**.
   - *(Optional for quick testing)* Disable **Confirm email** under **Authentication → Providers → Email**.
   - Provide your project URL and publishable/anon key either in `lib/data/supabase/supabase_config.dart` or via `--dart-define`:
     ```bash
     flutter run \
       --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
       --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY
     ```

3. **Run in default mode:**
   ```bash
   flutter run
   ```

4. **Check & test:**
   ```bash
   flutter analyze
   flutter test
   ```
