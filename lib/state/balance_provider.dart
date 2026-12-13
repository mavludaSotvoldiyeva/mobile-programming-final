import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/expense.dart';
import '../models/repayment.dart';
import '../models/roommate.dart';

/// Splits [amountUzs] equally between [memberIds] in whole UZS.
/// Leftover soums go one each to the first members in sorted ID order,
/// so the shares always add up to the exact total.
Map<String, int> allocateEqualShares(int amountUzs, List<String> memberIds) {
  final ids = memberIds.toSet().toList()..sort();
  if (ids.isEmpty) return {};
  final baseShare = amountUzs ~/ ids.length;
  final remainder = amountUzs % ids.length;
  return {
    for (var i = 0; i < ids.length; i++)
      ids[i]: baseShare + (i < remainder ? 1 : 0),
  };
}

/// Builds one net balance summary per roommate of [groupId].
List<BalanceSummary> calculateBalances({
  required String groupId,
  required List<Roommate> roommates,
  required List<Expense> expenses,
  required List<Repayment> repayments,
}) {
  final paid = <String, int>{};
  final share = <String, int>{};
  final sent = <String, int>{};
  final received = <String, int>{};

  for (final expense in expenses.where((e) => e.groupId == groupId)) {
    paid[expense.paidBy] = (paid[expense.paidBy] ?? 0) + expense.amountUzs;
    final shares = allocateEqualShares(expense.amountUzs, expense.sharedWith);
    shares.forEach((memberId, amount) {
      share[memberId] = (share[memberId] ?? 0) + amount;
    });
  }
  for (final repayment in repayments.where((r) => r.groupId == groupId)) {
    final from = repayment.fromMemberId;
    final to = repayment.toMemberId;
    sent[from] = (sent[from] ?? 0) + repayment.amountUzs;
    received[to] = (received[to] ?? 0) + repayment.amountUzs;
  }

  return [
    for (final roommate in roommates.where((r) => r.groupId == groupId))
      BalanceSummary(
        groupId: groupId,
        memberId: roommate.id,
        memberName: roommate.name,
        totalPaidUzs: paid[roommate.id] ?? 0,
        totalShareUzs: share[roommate.id] ?? 0,
        repaymentsSentUzs: sent[roommate.id] ?? 0,
        repaymentsReceivedUzs: received[roommate.id] ?? 0,
      ),
  ];
}

/// Calculates who directly owes whom inside [groupId].
/// Each sharer owes the payer their share; debts in opposite directions
/// between the same two roommates cancel out; repayments reduce the debt.
List<PairwiseDebt> calculatePairwiseDebts({
  required String groupId,
  required List<Expense> expenses,
  required List<Repayment> repayments,
}) {
  // owed[(a, b)] is how much member a owes member b before netting.
  final owed = <(String, String), int>{};
  void add(String from, String to, int amount) {
    if (from == to) return;
    owed[(from, to)] = (owed[(from, to)] ?? 0) + amount;
  }

  for (final expense in expenses.where((e) => e.groupId == groupId)) {
    final shares = allocateEqualShares(expense.amountUzs, expense.sharedWith);
    shares.forEach((memberId, amount) {
      add(memberId, expense.paidBy, amount);
    });
  }
  for (final repayment in repayments.where((r) => r.groupId == groupId)) {
    // Paying someone back cancels the same amount of debt to them.
    add(repayment.toMemberId, repayment.fromMemberId, repayment.amountUzs);
  }

  final debts = <PairwiseDebt>[];
  final checkedPairs = <(String, String)>{};
  for (final (a, b) in owed.keys) {
    // Visit each pair of roommates once, whichever direction comes first.
    final pair = a.compareTo(b) < 0 ? (a, b) : (b, a);
    if (!checkedPairs.add(pair)) continue;
    final net = (owed[(a, b)] ?? 0) - (owed[(b, a)] ?? 0);
    if (net == 0) continue;
    debts.add(
      PairwiseDebt(
        groupId: groupId,
        fromMemberId: net > 0 ? a : b,
        toMemberId: net > 0 ? b : a,
        amountUzs: net.abs(),
      ),
    );
  }
  debts.sort((a, b) {
    final byAmount = b.amountUzs.compareTo(a.amountUzs);
    if (byAmount != 0) return byAmount;
    final byFrom = a.fromMemberId.compareTo(b.fromMemberId);
    return byFrom != 0 ? byFrom : a.toMemberId.compareTo(b.toMemberId);
  });
  return debts;
}

/// The amount [fromMemberId] currently owes [toMemberId], or 0.
int debtBetween(
  List<PairwiseDebt> debts,
  String fromMemberId,
  String toMemberId,
) {
  for (final debt in debts) {
    if (debt.fromMemberId == fromMemberId && debt.toMemberId == toMemberId) {
      return debt.amountUzs;
    }
  }
  return 0;
}

/// Riverpod state for repayments. Balances and debts are never stored:
/// screens derive them from expenses plus this list with the functions above.
class BalanceNotifier extends Notifier<List<Repayment>> {
  @override
  List<Repayment> build() => const [];

  /// Adds [repayment] if the payer really owes the receiver at least that
  /// much, using the group's [expenses] and the repayments already recorded.
  /// Throws [ArgumentError] otherwise, so the ledger never goes wrong.
  void addRepayment(Repayment repayment, {required List<Expense> expenses}) {
    if (state.any((existing) => existing.id == repayment.id)) {
      throw ArgumentError('A repayment with this ID already exists.');
    }
    final debts = calculatePairwiseDebts(
      groupId: repayment.groupId,
      expenses: expenses,
      repayments: state,
    );
    final owed = debtBetween(
      debts,
      repayment.fromMemberId,
      repayment.toMemberId,
    );
    if (repayment.amountUzs > owed) {
      throw ArgumentError('The repayment is larger than the current debt.');
    }
    state = [...state, repayment];
  }

  /// Deletes a repayment, which brings the debt it paid back.
  void removeRepayment(String repaymentId) {
    state = state.where((repayment) => repayment.id != repaymentId).toList();
  }
}

final balanceProvider = NotifierProvider<BalanceNotifier, List<Repayment>>(
  BalanceNotifier.new,
);

/// Finds a repayment by ID, or null when it does not exist.
Repayment? findRepayment(List<Repayment> repayments, String repaymentId) {
  for (final repayment in repayments) {
    if (repayment.id == repaymentId) return repayment;
  }
  return null;
}
