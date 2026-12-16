# lib/data/

## 1. Responsibility

This folder is the app's only connection to the outside world: the REST API
clients (Central Bank of Uzbekistan rates, cloud expense templates, Google
Gemini) and the services that save data on the phone with
`shared_preferences`. It contains no UI and no Riverpod state.

## 2. Files in this Directory

- `currency_api_service.dart` - **REST API service** (Member 4). `CurrencyApiService`
  fetches live UZS rates with `http.get` from `https://cbu.uz/uz/arkhiv-kursov-valyut/json/`
  (keeps USD, EUR, RUB, KZT) and expense templates from `api/templates.json` in our
  GitHub repo. Turns network problems into a readable `CurrencyApiException`.
- `member_storage_service.dart` - **storage service** (Member 4). `MemberStorageService`
  saves and loads all roommates as one JSON list under the key `splitsplit_members_v1`.
- `repayment_storage_service.dart` - **storage service** (Member 3). `RepaymentStorageService`
  saves and loads recorded repayments under the key `splitsplit_repayments_v1`.
- `gemini_ai_service.dart` - **Cloud AI service + storage** (Member 5). `GeminiAiService`
  sends prompts to Gemini's `generateContent` endpoint with `http.post`
  (Telegram message parser and budget advisor). `AiLocalStorage` saves settings,
  the shopping checklist and AI insights, and `clearDemoData()` powers "Reset Demo Data".

## 3. Main Logic / Flow

**REST / AI calls:** a Notifier in `lib/state/` calls a service method ->
the service sends `http.get` / `http.post` with a timeout -> checks the status
code -> `jsonDecode` -> model `fromJson` -> returns typed objects. On no internet,
a timeout, a bad status code or invalid JSON it throws an exception with a short
message. The Notifier stores the result as `AsyncValue`, and the screen shows
Loading, Error + Retry, or Empty through `AsyncStateView`.

**Storage:** `SharedPreferences.getInstance()` -> read one JSON string by its key ->
`jsonDecode` -> model `fromJson`. Saving does the reverse with `toJson` ->
`jsonEncode` -> `setString`. `null` means nothing was saved yet (first launch),
so the Notifier saves the demo data. Damaged JSON throws `FormatException`, so the
app keeps the demo data instead of crashing. All keys start with `splitsplit_`.

## 4. Dependencies (Uses / Used By)

- **Uses:** `lib/models/` (`Roommate`, `CurrencyRate`, `ExpenseTemplate`, `Repayment`,
  AI models) and the packages `http` and `shared_preferences`.
- **Used by:** `lib/state/` (`member_api_provider.dart` uses the currency and member
  services, `ai_settings_provider.dart` uses the Gemini service) and `test/`
  (`member_api_test.dart`, `balance_test.dart`).
  Screens in `lib/ui/` never call these services directly.
