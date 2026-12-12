/// A record of money paid outside SplitSplit, in whole Uzbek soums.
/// Recording a repayment does not make a bank transfer.
class Repayment {
  final String id;
  final String groupId;
  final String fromMemberId;
  final String toMemberId;
  final int amountUzs;
  final String methodNote;
  final DateTime createdAt;

  Repayment({
    required this.id,
    required this.groupId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountUzs,
    this.methodNote = '',
    required this.createdAt,
  }) {
    if ([
      id,
      groupId,
      fromMemberId,
      toMemberId,
    ].any((value) => value.trim().isEmpty || value != value.trim())) {
      throw ArgumentError('IDs must be non-empty with no surrounding spaces.');
    }
    if (fromMemberId == toMemberId) {
      throw ArgumentError('A member cannot repay themselves.');
    }
    if (amountUzs <= 0) {
      throw ArgumentError.value(amountUzs, 'amountUzs', 'Must be positive.');
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'groupId': groupId,
    'fromMemberId': fromMemberId,
    'toMemberId': toMemberId,
    'amountUzs': amountUzs,
    'methodNote': methodNote,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Repayment.fromJson(Map<String, dynamic> json) {
    // Never silently truncate a fractional amount from saved data.
    final amount = json['amountUzs'];
    if (amount is! int) {
      throw const FormatException('Repayment amount must be an integer UZS.');
    }
    return Repayment(
      id: json['id'] as String,
      groupId: json['groupId'] as String,
      fromMemberId: json['fromMemberId'] as String,
      toMemberId: json['toMemberId'] as String,
      amountUzs: amount,
      methodNote: (json['methodNote'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

/// Read-only totals for one member, to be derived from the group's ledger.
/// This view model is not persisted as an independently editable balance.
class BalanceSummary {
  final String groupId;
  final String memberId;
  final String memberName;
  final int totalPaidUzs;
  final int totalShareUzs;
  final int repaymentsSentUzs;
  final int repaymentsReceivedUzs;

  const BalanceSummary({
    required this.groupId,
    required this.memberId,
    required this.memberName,
    required this.totalPaidUzs,
    required this.totalShareUzs,
    this.repaymentsSentUzs = 0,
    this.repaymentsReceivedUzs = 0,
  });

  // Positive: money to receive. Negative: money to pay.
  // Sending a repayment reduces debt; receiving one reduces credit.
  int get netBalanceUzs =>
      totalPaidUzs - totalShareUzs + repaymentsSentUzs - repaymentsReceivedUzs;
}

/// A direct debt between two roommates: [fromMemberId] owes [toMemberId].
/// Derived from expenses and repayments; never stored or edited directly.
class PairwiseDebt {
  final String groupId;
  final String fromMemberId;
  final String toMemberId;
  final int amountUzs;

  const PairwiseDebt({
    required this.groupId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amountUzs,
  });
}
