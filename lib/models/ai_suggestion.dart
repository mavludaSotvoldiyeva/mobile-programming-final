import 'package:flutter/material.dart' show ThemeMode;

/// Categories Gemini may return (same names as the expense module, plus Other).
const List<String> kExpenseCategories = ['Groceries', 'Utilities', 'Internet', 'Cleaning', 'Rent', 'Other'];

/// 200000 -> "200,000 UZS"
String formatUzs(int amount) {
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '${amount < 0 ? '-' : ''}$buffer UZS';
}

/// Accepts 200000, 200000.0 or "200,000" and returns 200000.
int parseUzsAmount(Object? raw) {
  if (raw is num) return raw.round();
  final wholePart = '${raw ?? ''}'.split('.').first;
  return int.tryParse(wholePart.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
}

/// Expense that Gemini extracted from a Telegram message (Screen 30).
class AiParsedExpense {
  const AiParsedExpense({required this.title, required this.amountUzs, required this.category});

  final String title;
  final int amountUzs;
  final String category;

  factory AiParsedExpense.fromJson(Map<String, dynamic> json) {
    final category = '${json['category'] ?? 'Other'}';
    return AiParsedExpense(
      title: '${json['title'] ?? 'Shared expense'}'.trim(),
      amountUzs: parseUzsAmount(json['amountUzs']),
      category: kExpenseCategories.contains(category) ? category : 'Other',
    );
  }

  Map<String, dynamic> toJson() => {'title': title, 'amountUzs': amountUzs, 'category': category};
}

/// Saving advice Gemini generated for one flat (Screen 31).
class AiBudgetReport {
  const AiBudgetReport({required this.summary, required this.tips, required this.monthlySavingsUzs});

  final String summary;
  final List<String> tips;
  final int monthlySavingsUzs;

  factory AiBudgetReport.fromJson(Map<String, dynamic> json) {
    final rawTips = json['tips'];
    return AiBudgetReport(
      summary: '${json['summary'] ?? ''}',
      tips: rawTips is List ? [for (final tip in rawTips) '$tip'] : const [],
      monthlySavingsUzs: parseUzsAmount(json['monthlySavingsUzs']),
    );
  }

  Map<String, dynamic> toJson() => {'summary': summary, 'tips': tips, 'monthlySavingsUzs': monthlySavingsUzs};
}

enum AiInsightType { parsedExpense, budgetReport }

/// An AI result the user saved on the phone (Screen 32).
class AiInsight {
  const AiInsight({
    required this.id,
    required this.type,
    required this.title,
    required this.details,
    required this.createdAt,
  });

  final String id;
  final AiInsightType type;
  final String title;
  final String details;
  final DateTime createdAt;

  factory AiInsight.fromJson(Map<String, dynamic> json) => AiInsight(
        id: json['id'] as String,
        type: AiInsightType.values.byName(json['type'] as String),
        title: json['title'] as String,
        details: json['details'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'details': details,
        'createdAt': createdAt.toIso8601String(),
      };
}

/// One row of the flat's shared To-Buy list (Screen 33).
class ChecklistItem {
  const ChecklistItem({required this.id, required this.title, this.isBought = false});

  final String id;
  final String title;
  final bool isBought;

  /// Seeded the first time a flat opens its checklist, so the demo is never empty.
  static const List<ChecklistItem> demoItems = [
    ChecklistItem(id: 'demo-milk', title: 'Milk'),
    ChecklistItem(id: 'demo-bread', title: 'Bread (non)'),
    ChecklistItem(id: 'demo-soap', title: 'Dish soap'),
  ];

  ChecklistItem copyWith({bool? isBought}) =>
      ChecklistItem(id: id, title: title, isBought: isBought ?? this.isBought);

  factory ChecklistItem.fromJson(Map<String, dynamic> json) => ChecklistItem(
        id: json['id'] as String,
        title: json['title'] as String,
        isBought: json['isBought'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'isBought': isBought};
}

/// Preferences saved in SharedPreferences (Screen 34).
class AppSettings {
  const AppSettings({this.userName = 'You', this.themeMode = ThemeMode.system, this.geminiApiKey = ''});

  final String userName;
  final ThemeMode themeMode;
  final String geminiApiKey;

  AppSettings copyWith({String? userName, ThemeMode? themeMode, String? geminiApiKey}) => AppSettings(
        userName: userName ?? this.userName,
        themeMode: themeMode ?? this.themeMode,
        geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      );

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        userName: json['userName'] as String? ?? 'You',
        themeMode: ThemeMode.values.byName(json['themeMode'] as String? ?? 'system'),
        geminiApiKey: json['geminiApiKey'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {'userName': userName, 'themeMode': themeMode.name, 'geminiApiKey': geminiApiKey};
}

/// One expense line the Budget Advisor sends to Gemini.
class AdvisorExpense {
  const AdvisorExpense({required this.title, required this.amountUzs, required this.category});

  final String title;
  final int amountUzs;
  final String category;
}

/// Everything the Budget Advisor needs about one flat.
class AdvisorInput {
  const AdvisorInput({
    required this.groupName,
    required this.monthlyBudgetUzs,
    required this.roommateCount,
    required this.expenses,
  });

  final String groupName;
  final int monthlyBudgetUzs;
  final int roommateCount;
  final List<AdvisorExpense> expenses;

  int get totalSpentUzs => expenses.fold<int>(0, (sum, expense) => sum + expense.amountUzs);
}

/// Equal-split calculator on the About screen: 200,000 UZS ÷ 4 = 50,000 UZS each.
class SplitGuide {
  const SplitGuide({this.totalUzs = 200000, this.people = 4});

  final int totalUzs;
  final int people;

  int get sharePerPerson => totalUzs ~/ people;
  int get remainder => totalUzs % people;
  int get payerGetsBack => sharePerPerson * (people - 1);

  SplitGuide copyWith({int? totalUzs, int? people}) =>
      SplitGuide(totalUzs: totalUzs ?? this.totalUzs, people: people ?? this.people);
}
