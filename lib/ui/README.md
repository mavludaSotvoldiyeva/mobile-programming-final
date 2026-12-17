# UI Layer (`lib/ui/`)
Overall information about ui
## 1. Responsibility
This directory contains the presentation layer of SplitSplit, separating full-page `Scaffold` screens from reusable stateless UI widgets with zero business or balance-calculation logic inside widget files.

## 2. Files in this Directory
- `README.md`: Documentation explaining the structure and boundaries of the UI layer.
- `screens/`: Subdirectory containing all 35 distinct routed `Scaffold` screens across the 5 team members.
- `widgets/`: Subdirectory containing shared UI components such as `AsyncStateView`, `ExpenseListTile`, and UZS currency formatters.

## 3. Main Logic / Flow
User interactions (form submissions, button taps, search queries, and category chip selections) are captured by widgets in `screens/` and `widgets/` and forwarded via callbacks or Riverpod `WidgetRef` actions to `lib/state/` providers, which rebuild the UI reactively.

## 4. Dependencies (Uses / Used By)
- **Uses:** `lib/models/` (for displaying immutable data fields) and `lib/state/` (for watching Riverpod state and triggering Notifier methods).
- **Used By:** `lib/app_router.dart` (which maps all 35 GoRouter routes to screens in `lib/ui/screens/`)
