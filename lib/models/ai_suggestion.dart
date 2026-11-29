import 'expense.dart';

/// Validated Gemini result. UZS amounts must be positive whole numbers.
class AiParsedExpense {
  final String title;
  final int amountUzs;
  final ExpenseCategory category;

  const AiParsedExpense({required this.title, required this.amountUzs, required this.category});

  factory AiParsedExpense.fromJson(Map<String, dynamic> json) {
    final title = json['title'];
    final amount = json['amountUzs'];
    final category = json['category'];
    if (title is! String || title.trim().isEmpty || amount is! num ||
        !amount.isFinite || amount <= 0 || amount > 1000000000000 ||
        amount != amount.round() || category is! String) {
      throw const FormatException('Invalid expense response.');
    }
    final categories = ExpenseCategory.values.where((e) => e.name == category.trim().toLowerCase());
    if (categories.isEmpty) throw const FormatException('Unknown expense category.');
    return AiParsedExpense(title: title.trim(), amountUzs: amount.toInt(), category: categories.first);
  }

  Map<String, dynamic> toJson() => {'title': title, 'amountUzs': amountUzs, 'category': category.name};
}

class ChecklistItem {
  final String id;
  final String groupId;
  final String title;
  final bool bought;
  const ChecklistItem({required this.id, required this.groupId, required this.title, this.bought = false});

  ChecklistItem copyWith({bool? bought}) => ChecklistItem(id: id, groupId: groupId, title: title, bought: bought ?? this.bought);
  factory ChecklistItem.fromJson(Map<String, dynamic> json) => ChecklistItem(id: json['id'] as String, groupId: json['groupId'] as String, title: json['title'] as String, bought: json['bought'] as bool? ?? false);
  Map<String, dynamic> toJson() => {'id': id, 'groupId': groupId, 'title': title, 'bought': bought};
}

class AppSettings {
  final String userName;
  final String themeMode;
  const AppSettings({this.userName = 'Student', this.themeMode = 'system'});
  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(userName: json['userName'] as String? ?? 'Student', themeMode: json['themeMode'] as String? ?? 'system');
  Map<String, dynamic> toJson() => {'userName': userName, 'themeMode': themeMode};
}

class SavedInsight {
  final String id;
  final String groupId;
  final String kind;
  final String text;
  final DateTime createdAt;
  final AiParsedExpense? expense;
  const SavedInsight({required this.id, required this.groupId, required this.kind, required this.text, required this.createdAt, this.expense});
  factory SavedInsight.fromJson(Map<String, dynamic> json) => SavedInsight(id: json['id'] as String, groupId: json['groupId'] as String, kind: json['kind'] as String, text: json['text'] as String, createdAt: DateTime.parse(json['createdAt'] as String), expense: json['expense'] == null ? null : AiParsedExpense.fromJson(Map<String, dynamic>.from(json['expense'] as Map)));
  Map<String, dynamic> toJson() => {'id': id, 'groupId': groupId, 'kind': kind, 'text': text, 'createdAt': createdAt.toIso8601String(), 'expense': expense?.toJson()};
}
