import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/ai_suggestion.dart';

/// Gemini model for both AI screens. Google retires old models, so it lives in one place.
const String kGeminiModel = 'gemini-3.8-flash';

/// Optional build-time key: flutter run --dart-define=GEMINI_API_KEY=your_key
const String kGeminiKeyFromEnv = String.fromEnvironment('GEMINI_API_KEY');

/// Error with a readable message for the Error + Retry card.
class AiServiceException implements Exception {
  const AiServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Cloud AI REST client: a plain http.post to Gemini's generateContent endpoint.
class GeminiAiService {
  GeminiAiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static final Uri _endpoint = Uri.parse(
    'https://generativelanguage.googleapis.com/v1beta/models/$kGeminiModel:generateContent',
  );

  /// Screen 30: raw Telegram text -> title, total UZS, category.
  Future<AiParsedExpense> parseTelegramMessage(String message, {required String apiKey}) async {
    final prompt = '''
You read expense messages that university roommates in Tashkent post in Telegram.
Return ONLY a JSON object with exactly these keys:
"title": a short English title (max 5 words),
"amountUzs": the TOTAL in Uzbek soums as an integer (add up every amount; "140k" means 140000),
"category": one of ${kExpenseCategories.join(', ')}.
Message: """$message"""''';
    return parseExpenseText(await _generate(prompt, apiKey: apiKey));
  }

  /// Screen 31: the flat's expenses -> summary + 3 saving tips in UZS.
  Future<AiBudgetReport> generateBudgetAdvice(AdvisorInput input, {required String apiKey}) async {
    final lines = input.expenses
        .map((expense) => '- ${expense.title} (${expense.category}): ${expense.amountUzs} UZS')
        .join('\n');
    final prompt = '''
You are a friendly budget coach for ${input.roommateCount} university students sharing the flat "${input.groupName}" in Tashkent.
Monthly budget: ${input.monthlyBudgetUzs} UZS. Spent so far: ${input.totalSpentUzs} UZS.
Expenses:
$lines
Return ONLY a JSON object with keys:
"summary": 2 sentences about their spending,
"tips": an array of 3 short, practical saving tips that mention amounts in UZS,
"monthlySavingsUzs": a realistic total monthly saving in UZS as an integer.''';
    return AiBudgetReport.fromJson(decodeJsonObject(await _generate(prompt, apiKey: apiKey)));
  }

  Future<String> _generate(String prompt, {required String apiKey}) async {
    if (apiKey.trim().isEmpty) {
      throw const AiServiceException('No Gemini API key yet. Add it in Settings, then tap Retry.');
    }
    try {
      final response = await _client
          .post(
            _endpoint,
            headers: {'Content-Type': 'application/json', 'x-goog-api-key': apiKey.trim()},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt},
                  ],
                },
              ],
              // Ask for pure JSON so jsonDecode() works on the answer.
              'generationConfig': {'responseMimeType': 'application/json'},
            }),
          )
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw AiServiceException(_httpErrorMessage(response));
      }
      return extractText(response.body);
    } on TimeoutException {
      throw const AiServiceException('Gemini took too long to answer. Tap Retry.');
    } on http.ClientException {
      throw const AiServiceException('No internet connection. Check Wi-Fi or mobile data and tap Retry.');
    }
  }

  static String _httpErrorMessage(http.Response response) {
    var detail = '';
    try {
      final error = (jsonDecode(response.body) as Map<String, dynamic>)['error'];
      if (error is Map<String, dynamic>) detail = '${error['message'] ?? ''}';
    } catch (_) {
      detail = '';
    }
    final message = switch (response.statusCode) {
      400 || 401 || 403 => 'Gemini rejected the request - check the API key in Settings. $detail',
      429 => 'Too many AI requests right now. Wait a minute, then tap Retry.',
      _ => 'Gemini error ${response.statusCode}. $detail',
    };
    return message.trim();
  }

  /// Reads candidates[0].content.parts[].text from a Gemini response body.
  static String extractText(String responseBody) {
    final json = jsonDecode(responseBody) as Map<String, dynamic>;
    final candidates = json['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw const AiServiceException('Gemini returned no answer. Try other wording and tap Retry.');
    }
    final content = (candidates.first as Map<String, dynamic>)['content'];
    final parts = content is Map<String, dynamic> ? content['parts'] : null;
    final text = parts is List
        ? parts
            .whereType<Map<String, dynamic>>()
            .where((part) => part['thought'] != true)
            .map((part) => '${part['text'] ?? ''}')
            .join()
        : '';
    if (text.trim().isEmpty) {
      throw const AiServiceException('Gemini returned an empty answer. Tap Retry.');
    }
    return text;
  }

  /// Removes markdown code fences if Gemini adds them, then decodes one JSON object.
  static Map<String, dynamic> decodeJsonObject(String text) {
    final cleaned = text.replaceAll(RegExp(r'```(json)?'), '').trim();
    try {
      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is List && decoded.isNotEmpty && decoded.first is Map<String, dynamic>) {
        return decoded.first as Map<String, dynamic>;
      }
    } on FormatException {
      // Not valid JSON: fall through to the friendly error below.
    }
    throw const AiServiceException('Gemini answered in an unexpected format. Tap Retry.');
  }

  /// Gemini text -> AiParsedExpense (also used by test 13).
  static AiParsedExpense parseExpenseText(String text) {
    final expense = AiParsedExpense.fromJson(decodeJsonObject(text));
    if (expense.amountUzs <= 0) {
      throw const AiServiceException('AI found no amount in that message. Add the sum and tap Retry.');
    }
    return expense;
  }
}

/// Member 5 persistence: JSON strings in SharedPreferences (survive an app restart).
class AiLocalStorage {
  static const String settingsKey = 'splitsplit_settings_v1';
  static const String _checklistPrefix = 'splitsplit_checklist_v1_';
  static const String _insightsPrefix = 'splitsplit_ai_insights_v1_';

  Future<AppSettings> loadSettings() async {
    final raw = (await SharedPreferences.getInstance()).getString(settingsKey);
    return raw == null ? const AppSettings() : AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(settingsKey, jsonEncode(settings.toJson()));
  }

  /// null = this flat never had a checklist (the notifier then seeds demo items).
  Future<List<ChecklistItem>?> loadChecklist(String groupId) async {
    final raw = (await SharedPreferences.getInstance()).getString('$_checklistPrefix$groupId');
    if (raw == null) return null;
    return [for (final item in jsonDecode(raw) as List) ChecklistItem.fromJson(item as Map<String, dynamic>)];
  }

  Future<void> saveChecklist(String groupId, List<ChecklistItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_checklistPrefix$groupId', jsonEncode([for (final item in items) item.toJson()]));
  }

  Future<List<AiInsight>> loadInsights(String groupId) async {
    final raw = (await SharedPreferences.getInstance()).getString('$_insightsPrefix$groupId');
    if (raw == null) return [];
    return [for (final insight in jsonDecode(raw) as List) AiInsight.fromJson(insight as Map<String, dynamic>)];
  }

  Future<void> saveInsights(String groupId, List<AiInsight> insights) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_insightsPrefix$groupId', jsonEncode([for (final insight in insights) insight.toJson()]));
  }

  /// "Reset Demo Data": deletes every splitsplit_* key of all 5 modules but keeps Settings.
  Future<void> clearDemoData() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((key) => key.startsWith('splitsplit_') && key != settingsKey).toList();
    for (final key in keys) {
      await prefs.remove(key);
    }
  }
}
