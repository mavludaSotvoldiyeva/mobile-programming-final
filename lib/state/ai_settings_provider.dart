import 'dart:async';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/gemini_ai_service.dart';
import '../models/ai_suggestion.dart';
import '../ui/widgets/uzs_format.dart';

// ---------------- Services ----------------

final geminiAiServiceProvider = Provider<GeminiAiService>((ref) => GeminiAiService());
final aiLocalStorageProvider = Provider<AiLocalStorage>((ref) => AiLocalStorage());

// ---------------- Settings (Screen 34) ----------------

final appSettingsProvider = AsyncNotifierProvider<AppSettingsNotifier, AppSettings>(AppSettingsNotifier.new);

class AppSettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() => ref.watch(aiLocalStorageProvider).loadSettings();

  Future<void> updateSettings({String? userName, ThemeMode? themeMode, String? geminiApiKey}) async {
    final storage = ref.read(aiLocalStorageProvider);
    final current = await future;
    if (!ref.mounted) return;
    final updated = current.copyWith(userName: userName, themeMode: themeMode, geminiApiKey: geminiApiKey);
    state = AsyncData(updated);
    await storage.saveSettings(updated);
  }

  /// "Reset Demo Data": wipes every module's saved data (settings stay) and reloads our lists.
  Future<void> resetDemoData() async {
    await ref.read(aiLocalStorageProvider).clearDemoData();
    if (!ref.mounted) return;
    ref.invalidate(checklistProvider);
    ref.invalidate(aiInsightsProvider);
  }
}

/// The key saved in Settings wins; otherwise the --dart-define key.
final geminiApiKeyProvider = Provider<String>((ref) {
  final savedKey = switch (ref.watch(appSettingsProvider)) {
    AsyncData(:final value) => value.geminiApiKey,
    _ => '',
  };
  return savedKey.isNotEmpty ? savedKey : kGeminiKeyFromEnv;
});

Future<String> _loadApiKey(Ref ref) async {
  final settings = await ref.read(appSettingsProvider.future);
  return settings.geminiApiKey.isNotEmpty ? settings.geminiApiKey : kGeminiKeyFromEnv;
}

// ---------------- Telegram parser (Screen 30) ----------------

/// AsyncData(null) = nothing parsed yet -> the screen shows its Empty/prompt state.
final aiParserProvider =
    AsyncNotifierProvider.autoDispose<AiParserNotifier, AiParsedExpense?>(AiParserNotifier.new);

class AiParserNotifier extends AsyncNotifier<AiParsedExpense?> {
  @override
  FutureOr<AiParsedExpense?> build() => null;

  Future<void> parse(String message) async {
    final service = ref.read(geminiAiServiceProvider);
    final apiKeyFuture = _loadApiKey(ref);
    state = const AsyncLoading();
    try {
      final apiKey = await apiKeyFuture;
      if (!ref.mounted) return;
      final result = await service.parseTelegramMessage(message, apiKey: apiKey);
      if (!ref.mounted) return; // user left the screen while Gemini was answering
      state = AsyncData(result);
    } catch (error, stackTrace) {
      if (!ref.mounted) return;
      state = AsyncError(error, stackTrace);
    }
  }
}

// ---------------- Budget advisor (Screen 31) ----------------

/// WIRE-UP POINT - the only place that touches teammates' code.
/// Replace the body with Komil's group + Mavluda's expenses for [groupId], e.g.
///   expenses: [for (final e in groupExpenses) AdvisorExpense(title: e.title, amountUzs: e.amount, category: e.category.name)]
/// Until then the advisor shows its Empty state.
final advisorInputProvider = Provider.family<AdvisorInput, String>((ref, groupId) {
  return const AdvisorInput(groupName: 'Our flat', monthlyBudgetUzs: 0, roommateCount: 4, expenses: []);
});

final aiAdvisorProvider =
    AsyncNotifierProvider.family<AiAdvisorNotifier, AiBudgetReport?, String>(AiAdvisorNotifier.new);

class AiAdvisorNotifier extends AsyncNotifier<AiBudgetReport?> {
  AiAdvisorNotifier(this.groupId);

  final String groupId;

  @override
  FutureOr<AiBudgetReport?> build() => null;

  Future<void> generate() async {
    final input = ref.read(advisorInputProvider(groupId));
    if (input.expenses.isEmpty) return;
    final service = ref.read(geminiAiServiceProvider);
    final apiKeyFuture = _loadApiKey(ref);
    state = const AsyncLoading();
    try {
      final apiKey = await apiKeyFuture;
      if (!ref.mounted) return;
      final report = await service.generateBudgetAdvice(input, apiKey: apiKey);
      if (!ref.mounted) return;
      state = AsyncData(report);
    } catch (error, stackTrace) {
      if (!ref.mounted) return;
      state = AsyncError(error, stackTrace);
    }
  }
}

// ---------------- Saved insights (Screen 32) ----------------

final aiInsightsProvider =
    AsyncNotifierProvider.family<AiInsightsNotifier, List<AiInsight>, String>(AiInsightsNotifier.new);

class AiInsightsNotifier extends AsyncNotifier<List<AiInsight>> {
  AiInsightsNotifier(this.groupId);

  final String groupId;

  @override
  Future<List<AiInsight>> build() => ref.watch(aiLocalStorageProvider).loadInsights(groupId);

  Future<void> saveParsedExpense(AiParsedExpense expense) => _add(
        AiInsightType.parsedExpense,
        expense.title,
        '${formatUzs(expense.amountUzs)} · ${expense.category}',
      );

  Future<void> saveBudgetReport(AiBudgetReport report) => _add(
        AiInsightType.budgetReport,
        'Budget advice',
        '${report.summary}\n• ${report.tips.join('\n• ')}\nPossible saving: ${formatUzs(report.monthlySavingsUzs)} a month',
      );

  Future<void> delete(String id) => _update((insights) => insights.where((insight) => insight.id != id).toList());

  Future<void> _add(AiInsightType type, String title, String details) {
    final insight = AiInsight(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: type,
      title: title,
      details: details,
      createdAt: DateTime.now(),
    );
    return _update((insights) => [insight, ...insights]);
  }

  Future<void> _update(List<AiInsight> Function(List<AiInsight> insights) change) async {
    final storage = ref.read(aiLocalStorageProvider);
    final current = await future;
    if (!ref.mounted) return;
    final updated = change(current);
    state = AsyncData(updated);
    await storage.saveInsights(groupId, updated);
  }
}

// ---------------- Shopping checklist (Screen 33) ----------------

final checklistProvider =
    AsyncNotifierProvider.family<ChecklistNotifier, List<ChecklistItem>, String>(ChecklistNotifier.new);

class ChecklistNotifier extends AsyncNotifier<List<ChecklistItem>> {
  ChecklistNotifier(this.groupId);

  final String groupId;

  @override
  Future<List<ChecklistItem>> build() async {
    final storage = ref.watch(aiLocalStorageProvider);
    final saved = await storage.loadChecklist(groupId);
    if (saved != null) return saved;
    if (!ref.mounted) return const [];
    await storage.saveChecklist(groupId, ChecklistItem.demoItems); // first launch: seed demo items
    return ChecklistItem.demoItems;
  }

  Future<void> addItem(String title) => _update((items) => [
        ...items,
        ChecklistItem(id: DateTime.now().microsecondsSinceEpoch.toString(), title: title.trim()),
      ]);

  Future<void> toggleBought(String id) => _update((items) => [
        for (final item in items) item.id == id ? item.copyWith(isBought: !item.isBought) : item,
      ]);

  Future<void> removeItem(String id) => _update((items) => items.where((item) => item.id != id).toList());

  Future<void> clearBought() => _update((items) => items.where((item) => !item.isBought).toList());

  Future<void> _update(List<ChecklistItem> Function(List<ChecklistItem> items) change) async {
    final storage = ref.read(aiLocalStorageProvider);
    final current = await future;
    if (!ref.mounted) return;
    final updated = change(current);
    state = AsyncData(updated);
    await storage.saveChecklist(groupId, updated);
  }
}

// ---------------- About screen calculator (Screen 35) ----------------

final splitGuideProvider = NotifierProvider<SplitGuideNotifier, SplitGuide>(SplitGuideNotifier.new);

class SplitGuideNotifier extends Notifier<SplitGuide> {
  @override
  SplitGuide build() => const SplitGuide();

  void setTotal(String text) => state = state.copyWith(totalUzs: parseUzsAmount(text));

  void setPeople(int people) => state = state.copyWith(people: people < 1 ? 1 : (people > 10 ? 10 : people));
}
