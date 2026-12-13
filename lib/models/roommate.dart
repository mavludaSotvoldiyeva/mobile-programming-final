
/// Represents a roommate living in a shared apartment group.
/// Owned by Member 4 (Dilnavoz Sultonova).
class Roommate {
  final String id;
  final String groupId;
  final String name;
  final String telegramUsername;
  final String roomNote;
  final String phoneNote;

  const Roommate({
    required this.id,
    required this.groupId,
    required this.name,
    this.telegramUsername = '',
    this.roomNote = '',
    this.phoneNote = '',
  });

  /// Creates an updated copy of this [Roommate]
  /// while keeping unchanged fields.
  Roommate copyWith({
    String? id,
    String? groupId,
    String? name,
    String? telegramUsername,
    String? roomNote,
    String? phoneNote,
  }) {
    return Roommate(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      name: name ?? this.name,
      telegramUsername: telegramUsername ?? this.telegramUsername,
      roomNote: roomNote ?? this.roomNote,
      phoneNote: phoneNote ?? this.phoneNote,
    );
  }

  /// Converts this [Roommate] into a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'groupId': groupId,
      'name': name,
      'telegramUsername': telegramUsername,
      'roomNote': roomNote,
      'phoneNote': phoneNote,
    };
  }

  /// Reconstructs a [Roommate] from a decoded JSON map.
  factory Roommate.fromJson(Map<String, dynamic> json) {
    return Roommate(
      id: json['id'] as String,
      groupId: json['groupId'] as String,
      name: json['name'] as String,
      telegramUsername:
          (json['telegramUsername'] as String?) ?? '',
      roomNote: (json['roomNote'] as String?) ?? '',
      phoneNote: (json['phoneNote'] as String?) ?? '',
    );
  }
}

/// One official exchange rate from the Central Bank of Uzbekistan (CBU).
/// Example: 1 USD = 12,185.77 UZS on 13.12.2026.
class CurrencyRate {
  final String code;
  final String name;
  final int nominal;
  final double rateUzs;
  final double diffUzs;
  final String date;

  const CurrencyRate({
    required this.code,
    required this.name,
    required this.rateUzs,
    this.nominal = 1,
    this.diffUzs = 0,
    this.date = '',
  });

  /// How many UZS one single unit of this currency costs.
  double get uzsPerUnit => rateUzs / nominal;

  /// Parses one item of the CBU JSON API.
  /// CBU sends numbers as strings, e.g. "Rate": "12185.77".
  factory CurrencyRate.fromCbuJson(Map<String, dynamic> json) {
    return CurrencyRate(
      code: json['Ccy'] as String,
      name: (json['CcyNm_EN'] as String?) ?? (json['Ccy'] as String),
      nominal: int.tryParse('${json['Nominal']}') ?? 1,
      rateUzs: double.tryParse('${json['Rate']}') ?? 0,
      diffUzs: double.tryParse('${json['Diff']}') ?? 0,
      date: (json['Date'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'name': name,
      'nominal': nominal,
      'rateUzs': rateUzs,
      'diffUzs': diffUzs,
      'date': date,
    };
  }
}

/// A common student household expense loaded from the cloud templates API,
/// e.g. "Uztelecom Internet - 120,000 UZS".
class ExpenseTemplate {
  final String id;
  final String title;
  final int amountUzs;
  final String category;
  final String note;

  const ExpenseTemplate({
    required this.id,
    required this.title,
    required this.amountUzs,
    required this.category,
    this.note = '',
  });

  factory ExpenseTemplate.fromJson(Map<String, dynamic> json) {
    return ExpenseTemplate(
      id: '${json['id']}',
      title: json['title'] as String,
      amountUzs: (json['amountUzs'] as num).round(),
      category: (json['category'] as String?) ?? 'groceries',
      note: (json['note'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amountUzs': amountUzs,
      'category': category,
      'note': note,
    };
  }
}
