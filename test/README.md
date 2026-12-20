# SplitSplit tests

## 1. Responsibility

Unit tests check calculations, parsing and storage. Widget tests exercise forms, navigation and screen states.

## 2. Files in this directory

| File | Coverage |
| --- | --- |
| `ai_settings_test.dart` | Gemini parsing and retry, six routes, group isolation, settings, checklist persistence and reset. |
| `balance_test.dart` | Debt calculations, repayments, persistence, settlement routes and balance widgets. |
| `expense_test.dart` | Group spending, category filtering and validation of the Add Expense form. |
| `group_test.dart` | Group lifecycle, search, JSON storage and group creation. |
| `member_api_test.dart` | Currency parsing and conversion, retry actions, roommate search, validation and storage. |
| `members_list_screen_test.dart` | Roommate details and the empty list state. |
| `widget_test.dart` | The welcome screen title and Enter App button. |

## 3. Main logic and flow

Run these commands from the directory containing `pubspec.yaml`.

```sh
flutter pub get
flutter test test/ai_settings_test.dart
flutter test
flutter analyze
```

The persistence checks start with mock preferences, save through a Riverpod container and read the values through a fresh container. The parser uses fixture data so tests require no Gemini key.

## 4. Dependencies

The Flutter test runner discovers files ending in `_test.dart`. Tests import the application through `package:split_split/`, use Flutter and Riverpod for widget state and replace device preferences with the shared_preferences mock. Application code does not import this directory.
