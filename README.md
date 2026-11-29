# SplitSplit (RoomSplit)

**SplitSplit** is a Flutter mobile application built for university students sharing rented apartments in Tashkent to track shared household expenses in **Uzbek soums (UZS)**, calculate equal-split balances, and record repayments cleanly without messy Telegram messages.

---

## 1. App Overview & Core Flows

- **Target Users:** University roommates in Tashkent sharing rented flats (2–5 roommates).
- **5 Core Flows:**
  1. **My Groups:** Create, edit, archive, and manage shared apartment groups.
  2. **Group Dashboard:** View total UZS spent, roommate count, monthly budget progress, and activity logs.
  3. **Add & Track Expenses:** Record shared household expenses in UZS with equal-split calculations and category filters.
  4. **View Balances:** Inspect per-roommate net balances (+UZS to receive, -UZS owed, or settled 0 UZS).
  5. **Record Repayments ("Settle Up"):** Log cash/Click/Payme repayments between roommates and export summaries for Telegram.
- **Additional Capabilities:**
  - **Local Persistence:** JSON serialization persisted via `shared_preferences` so all user data survives app restarts.
  - **REST API Integration:** Live UZS exchange rates from the Central Bank of Uzbekistan (`cbu.uz` JSON API) and cloud expense templates.
  - **Cloud AI Model:** Google Gemini Flash REST API to parse raw Telegram expense messages into structured UZS expenses and generate saving tips.

---

## 2. Technical Stack & Architecture

- **SDK:** Flutter 3.x / Dart 3.x
- **State Management:** `flutter_riverpod: ^3.0.0` (`NotifierProvider` & `AsyncNotifierProvider`)
- **Navigation:** `go_router: ^14.0.0` (35 named routes with path/query parameters)
- **Networking (REST & AI):** `http: ^1.2.0`
- **Local Persistence:** `shared_preferences: ^2.3.0`
- **Testing:** `flutter_test` (Unit & Widget tests)

### Directory Structure

```text
split_split/
├── pubspec.yaml
├── README.md
├── lib/
│   ├── main.dart
│   ├── app_router.dart
│   ├── models/        # Immutable data models with toJson / fromJson
│   ├── data/          # SharedPreferences services & REST/AI API clients
│   ├── state/         # Riverpod Notifiers & AsyncNotifiers
│   └── ui/
│       ├── screens/   # 35 distinct Scaffold screens (7 per team member)
│       └── widgets/   # Shared reusable stateless UI components
└── test/              # 15 automated unit and widget tests (3 per member)
```

---

## 3. How to Run & Verify

1. **Install dependencies:**
   ```bash
   flutter pub get
   ```
2. **Run the app on an emulator or device:**
   ```bash
   flutter run
   ```
3. **Run static analysis:**
   ```bash
   flutter analyze
   ```
4. **Run automated tests:**
   ```bash
   flutter test
   ```

---

## 4. Team Winx — 5-Member Work Distribution (35 Screens)

| Member | Role & Module | Owned Model / Data / State Files | Assigned 7 Screens (`lib/ui/screens/`) |
| :--- | :--- | :--- | :--- |
| **1. Komil Qodirov** | Apartment Groups, Navigation & Core Hub | `lib/main.dart`, `lib/app_router.dart`, `lib/models/group.dart`, `lib/data/group_storage_service.dart`, `lib/state/group_provider.dart` | 1. `WelcomeSplashScreen` (`/welcome`)<br>2. `MyGroupsListScreen` (`/groups`)<br>3. `CreateGroupScreen` (`/groups/create`)<br>4. `EditGroupScreen` (`/groups/:groupId/edit`)<br>5. `GroupDashboardScreen` (`/groups/:groupId`)<br>6. `GroupArchiveScreen` (`/groups/archived`)<br>7. `GroupActivityLogScreen` (`/groups/:groupId/activity`) |
| **2. Mavluda Sotvoldiyeva** | Shared Expenses, Categories & Budget Tracking | `lib/models/expense.dart`, `lib/data/expense_storage_service.dart`, `lib/state/expense_provider.dart`, `lib/ui/widgets/expense_list_tile.dart` | 8. `ExpenseListScreen` (`/groups/:groupId/expenses`)<br>9. `AddExpenseScreen` (`/groups/:groupId/expenses/add`)<br>10. `EditExpenseScreen` (`/groups/:groupId/expenses/:expenseId/edit`)<br>11. `ExpenseDetailScreen` (`/groups/:groupId/expenses/:expenseId`)<br>12. `ExpenseCategoryScreen` (`/groups/:groupId/categories`)<br>13. `ExpenseSearchScreen` (`/groups/:groupId/expenses/search`)<br>14. `MonthlyBudgetScreen` (`/groups/:groupId/budget`) |
| **3. Nurlan Maxsudov** | Balances Calculation Engine & Settle Up Repayments | `lib/models/repayment.dart`, `lib/data/repayment_storage_service.dart`, `lib/state/balance_provider.dart`, `lib/ui/widgets/balance_badge.dart` | 15. `BalancesOverviewScreen` (`/groups/:groupId/balances`)<br>16. `SettleUpListScreen` (`/groups/:groupId/settle-up`)<br>17. `RecordRepaymentScreen` (`/groups/:groupId/settle-up/record`)<br>18. `RepaymentHistoryScreen` (`/groups/:groupId/repayments`)<br>19. `RepaymentDetailScreen` (`/groups/:groupId/repayments/:repaymentId`)<br>20. `MemberBalanceLedgerScreen` (`/groups/:groupId/balances/:memberId`)<br>21. `ExportSettlementScreen` (`/groups/:groupId/settle-up/export`) |
| **4. Dilnavoz Sultonova** | Roommates Management & REST API Integration | `lib/models/roommate.dart`, `lib/data/currency_api_service.dart`, `lib/state/member_api_provider.dart`, `lib/ui/widgets/async_state_view.dart` | 22. `MembersListScreen` (`/groups/:groupId/members`)<br>23. `AddMemberScreen` (`/groups/:groupId/members/add`)<br>24. `MemberProfileScreen` (`/groups/:groupId/members/:memberId`)<br>25. `EditMemberScreen` (`/groups/:groupId/members/:memberId/edit`)<br>26. `CurrencyRatesApiScreen` (`/currency-rates`)<br>27. `CurrencyConverterScreen` (`/currency-converter`)<br>28. `ExpenseTemplatesApiScreen` (`/groups/:groupId/templates`) |
| **5. Member 5** | Cloud AI Model (Gemini), Checklist & App Settings | `lib/models/ai_suggestion.dart`, `lib/data/gemini_ai_service.dart`, `lib/state/ai_settings_provider.dart`, `lib/ui/widgets/app_drawer_nav.dart` | 29. `AiAssistantHubScreen` (`/groups/:groupId/ai`)<br>30. `AiTelegramParserScreen` (`/groups/:groupId/ai/parser`)<br>31. `AiBudgetAdvisorScreen` (`/groups/:groupId/ai/advisor`)<br>32. `AiSavedInsightsScreen` (`/groups/:groupId/ai/saved`)<br>33. `ShoppingChecklistScreen` (`/groups/:groupId/checklist`)<br>34. `AppSettingsScreen` (`/settings`)<br>35. `AboutAndGuideScreen` (`/about`) |
