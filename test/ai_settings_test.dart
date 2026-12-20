import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:split_split/app_router.dart';
import 'package:split_split/data/gemini_ai_service.dart';
import 'package:split_split/models/ai_suggestion.dart';
import 'package:split_split/state/ai_settings_provider.dart';
import 'package:split_split/ui/screens/ai_assistant_hub_screen.dart';
import 'package:split_split/ui/screens/ai_budget_advisor_screen.dart';
import 'package:split_split/ui/screens/ai_saved_insights_screen.dart';
import 'package:split_split/ui/screens/ai_telegram_parser_screen.dart';
import 'package:split_split/ui/screens/app_settings_screen.dart';
import 'package:split_split/ui/screens/shopping_checklist_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Test 13 - unit: Gemini REST response -> AiParsedExpense
  test('parses Gemini JSON output into AiParsedExpense', () {
    final geminiResponse = jsonEncode({
      'candidates': [
        {
          'content': {
            'role': 'model',
            'parts': [
              {
                'text': '{"title": "Electricity & Detergent", "amountUzs": 200000, "category": "Utilities"}',
              },
            ],
          },
          'finishReason': 'STOP',
        },
      ],
    });

    final expense = GeminiAiService.parseExpenseText(
      GeminiAiService.extractText(geminiResponse),
    );

    expect(expense.title, 'Electricity & Detergent');
    expect(expense.amountUzs, 200000);
    expect(expense.category, 'Utilities');
  });

  // Test 14 - unit: checklist toggle + settings survive an app restart
  test(
    'checklist toggle and settings are saved to SharedPreferences',
    () async {
      SharedPreferences.setMockInitialValues({});

      final firstRun = ProviderContainer();
      addTearDown(firstRun.dispose);
      final items = await firstRun.read(checklistProvider('flat42').future);
      expect(items.map((item) => item.title), contains('Milk'));
      await firstRun
          .read(checklistProvider('flat42').notifier)
          .toggleBought(items.first.id);
      await firstRun
          .read(appSettingsProvider.notifier)
          .updateSettings(userName: 'Dilbek', themeMode: ThemeMode.dark);

      // New container = app restarted; data must load back from storage.
      final secondRun = ProviderContainer();
      addTearDown(secondRun.dispose);
      final reloadedItems = await secondRun.read(
        checklistProvider('flat42').future,
      );
      final reloadedSettings = await secondRun.read(appSettingsProvider.future);

      expect(reloadedItems.first.isBought, isTrue);
      expect(reloadedSettings.userName, 'Dilbek');
      expect(reloadedSettings.themeMode, ThemeMode.dark);
    },
  );

  // Test 15 - widget: the parser starts in its Empty/prompt state
  testWidgets('AiTelegramParserScreen shows the prompt state before parsing', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: AiTelegramParserScreen(groupId: 'flat42')),
      ),
    );
    expect(
      find.text('Paste a Telegram expense message and tap "Parse with AI".'),
      findsOneWidget,
    );
    expect(find.text('Parse with AI'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('all six routes open and the advisor only counts this flat', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const group = '/groups/chilonzor-flat-42';
    final router = createAppRouter(initialLocation: '$group/ai');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AiAssistantHubScreen), findsOneWidget);
    for (final entry in {
      '$group/ai/parser': AiTelegramParserScreen,
      '$group/ai/saved': AiSavedInsightsScreen,
      '$group/checklist': ShoppingChecklistScreen,
      '/settings': AppSettingsScreen,
      '$group/ai/advisor': AiBudgetAdvisorScreen,
    }.entries) {
      router.go(entry.key);
      await tester.pumpAndSettle();
      expect(find.byType(entry.value), findsOneWidget, reason: entry.key);
    }
    final advisor = tester.widget<AiBudgetAdvisorScreen>(
      find.byType(AiBudgetAdvisorScreen),
    );
    expect(advisor.input.totalSpentUzs, 320000);
    router.go('/groups/other-flat/ai/advisor');
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<AiBudgetAdvisorScreen>(find.byType(AiBudgetAdvisorScreen))
          .input
          .expenses,
      isEmpty,
    );
  });

  testWidgets('Retry sends the message again and renders the parsed amount', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await AiLocalStorage().saveSettings(
      const AppSettings(geminiApiKey: 'test-only'),
    );
    var attempts = 0;
    final client = MockClient((request) async {
      attempts++;
      expect(request.method, 'POST');
      expect(request.headers['x-goog-api-key'], 'test-only');
      expect(request.body, contains('140000'));
      if (attempts == 1) return http.Response('{}', 429);
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'text': '{"title":"Electricity & Detergent","amountUzs":200000,"category":"Utilities"}',
                  },
                ],
              },
            },
          ],
        }),
        200,
      );
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          geminiAiServiceProvider.overrideWithValue(
            GeminiAiService(client: client),
          ),
        ],
        child: const MaterialApp(
          home: AiTelegramParserScreen(groupId: 'flat42'),
        ),
      ),
    );
    await tester.tap(find.text('Use example message'));
    await tester.tap(find.text('Parse with AI'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('200,000 UZS'), findsOneWidget);
  });

  test(
    'saved results stay in their flat and resetting demo data keeps settings',
    () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await container
          .read(appSettingsProvider.notifier)
          .updateSettings(userName: 'Dilbek');
      await container
          .read(aiInsightsProvider('flat42').notifier)
          .saveParsedExpense(
            const AiParsedExpense(
              title: 'Milk',
              amountUzs: 12000,
              category: 'Groceries',
            ),
          );
      await container.read(checklistProvider('flat42').future);
      await container
          .read(checklistProvider('flat42').notifier)
          .addItem('Rice');
      final storage = AiLocalStorage();
      expect((await storage.loadInsights('flat42')).single.title, 'Milk');
      expect(await storage.loadInsights('other'), isEmpty);
      expect(await storage.loadChecklist('other'), isNull);
      await container.read(appSettingsProvider.notifier).resetDemoData();
      expect(await storage.loadInsights('flat42'), isEmpty);
      expect(await storage.loadChecklist('flat42'), isNull);
      expect((await storage.loadSettings()).userName, 'Dilbek');
    },
  );
}
