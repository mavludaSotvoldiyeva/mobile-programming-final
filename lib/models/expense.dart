enum ExpenseCategory { groceries, utilities, internet, cleaning, rent }

class Expense {
  final String id;
  final String groupId;
  final String title;
  final int amountUzs;
  final ExpenseCategory category;
  final String paidBy;
  final List<String> sharedWith;
  final DateTime createdAt;

  Expense({
    required this.id,
    required this.groupId,
    required this.title,
    required this.amountUzs,
    required this.category,
    required this.paidBy,
    required List<String> sharedWith,
    required this.createdAt,
  }) : sharedWith = List.unmodifiable(sharedWith);

  double get amountPerPerson {
    if (sharedWith.isEmpty) return 0;
    return amountUzs / sharedWith.length;
  }

  Expense copyWith({
    String? id,
    String? groupId,
    String? title,
    int? amountUzs,
    ExpenseCategory? category,
    String? paidBy,
    List<String>? sharedWith,
    DateTime? createdAt,
  }) {
    return Expense(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      title: title ?? this.title,
      amountUzs: amountUzs ?? this.amountUzs,
      category: category ?? this.category,
      paidBy: paidBy ?? this.paidBy,
      sharedWith: sharedWith ?? this.sharedWith,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'groupId': groupId,
      'title': title,
      'amountUzs': amountUzs,
      'category': category.name,
      'paidBy': paidBy,
      'sharedWith': sharedWith,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'] as String,
      groupId: json['groupId'] as String,
      title: json['title'] as String,
      amountUzs: (json['amountUzs'] as num).toInt(),
      category: ExpenseCategory.values.byName(json['category'] as String),
      paidBy: json['paidBy'] as String,
      sharedWith: List<String>.from(json['sharedWith'] as List),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
