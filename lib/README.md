# `lib/` Directory

## 1. Responsibility
This directory is the root Dart source folder of **SplitSplit**, containing the application entry point (`main.dart`), the declarative `GoRouter` navigation configuration (`app_router.dart`), and the four architectural layers (`models/`, `data/`, `state/`, and `ui/`).

## 2. Files in this Directory
- `main.dart` — Application entry point that wraps `SplitSplitApp` inside Riverpod's `ProviderScope` and configures `MaterialApp.router` with the Material 3 theme and `appRouter`.
- `app_router.dart` — Declarative `GoRouter` configuration defining all 35 named routes and nested path/query arguments (`:groupId`, `:expenseId`, `:memberId`, `:repaymentId`) connected to Riverpod state providers and screens.
- `models/` — Immutable domain model classes (`Group`, `ActivityLogItem`, `Expense`, `Repayment`, `BalanceSummary`, `Roommate`, `CurrencyRate`, `ExpenseTemplate`, AI/checklist/settings models) with handwritten `toJson()` and `fromJson()` serialization.
- `data/` — Local `shared_preferences` JSON persistence services and REST/Cloud AI HTTP clients (`cbu.uz`, expense templates, Gemini API).
- `state/` — Riverpod `Notifier` and `AsyncNotifier` providers encapsulating business logic, filtering, equal-split calculations, and loading/error/data async states.
- `ui/` — Presentation layer split into single-purpose `screens/` and shared reusable `widgets/`.

## 3. Main Logic / Flow
At startup, `main()` mounts `ProviderScope` at the root of the widget tree and launches `SplitSplitApp` via `MaterialApp.router(routerConfig: appRouter)` starting on `/welcome`. `GoRouter` resolves routes, extracts parameters such as `:groupId`, and constructs screens from `lib/ui/screens/`. Screens watch Riverpod providers in `lib/state/` and dispatch user actions to `Notifier` / `AsyncNotifier` classes, which update immutable state and persist JSON locally or call external REST/AI endpoints through services in `lib/data/`.

## 4. Dependencies (Uses / Used By)
- **Uses:** `flutter/material.dart`, `flutter_riverpod`, `go_router`, `http`, `shared_preferences`, plus subdirectories `lib/models/`, `lib/data/`, `lib/state/`, and `lib/ui/`.
- **Used By:** Flutter runtime entry point (`lib/main.dart`) and automated unit/widget tests in `test/`.
