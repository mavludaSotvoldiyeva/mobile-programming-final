# Shared widgets and formatters

## 1. Responsibility

This directory keeps reusable visual components and UZS formatting consistent across SplitSplit screens.

## 2. Files in this directory

| File | Purpose |
| --- | --- |
| `ai_state_widgets.dart` | Displays an AI prompt, progress indicator or error with a Retry action. |
| `app_drawer_nav.dart` | Opens global destinations and adds flat-specific links when a group ID is available. |
| `async_state_view.dart` | Maps a Riverpod async value to loading, error, empty or populated content. |
| `balance_badge.dart` | Shows the signed balance in green, the error colour or a neutral colour. |
| `expense_list_tile.dart` | Renders a tappable expense row with a category initial and formatted amount. |
| `uzs_format.dart` | Formats whole soums with thousands separators and dates with a 24-hour clock. |

## 3. Main logic and flow

Screens supply values and callbacks. For example, an AI screen passes a retry callback to `AiErrorRetry`. The widget invokes it when the user taps Retry, and the screen rebuilds when its provider changes. The drawer closes before opening the selected route.

## 4. Dependencies

Screens in `lib/ui/screens/` use these components. The AI state layer also uses `formatUzs` for saved insights. Components use Flutter Material, Riverpod, go_router and the expense model in `lib/models/`. They do not make network requests or write to storage.
