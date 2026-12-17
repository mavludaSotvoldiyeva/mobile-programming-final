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

### Local Persistence & Demo Seeding

All domain models serialize to JSON via handwritten `toJson()` and `fromJson()` methods and persist across app restarts using `shared_preferences` (`splitsplit_groups_v1`, `splitsplit_group_activity_v1`, `splitsplit_expenses_v1`, `splitsplit_repayments_v1`, `splitsplit_members_v1`, and `splitsplit_settings_v1`). On first launch when storage is empty, the app seeds a demo apartment (`"Chilonzor Student Flat #42"` with 4 roommates and sample UZS expenses) and saves it immediately.

### Directory Structure

```text
split_split/
├── pubspec.yaml
├── README.md
├── lib/
│   ├── README.md              # Top-level architecture & entry point overview
│   ├── main.dart              # ProviderScope + MaterialApp.router(routerConfig: appRouter)
│   ├── app_router.dart        # GoRouter configuration with all 35 named routes
│   ├── models/                # Immutable data models with toJson / fromJson
│   ├── data/                  # SharedPreferences services & REST/AI API clients + README.md
│   ├── state/                 # Riverpod Notifiers & AsyncNotifiers
│   └── ui/
│       ├── screens/           # 35 distinct Scaffold screens + README.md
│       └── widgets/           # Shared reusable stateless UI components
└── test/                      # Automated unit and widget tests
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
