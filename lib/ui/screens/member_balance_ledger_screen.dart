import 'package:flutter/material.dart';

import '../../models/repayment.dart';
import '../widgets/uzs_format.dart';

/// Screen 20: one roommate's personal ledger. Shows how the net balance is
/// built (paid - share + sent - received) and their direct debts.
class MemberBalanceLedgerScreen extends StatelessWidget {
  static const String routePath = '/groups/:groupId/balances/:memberId';

  final String groupId;
  final String memberId;
  final BalanceSummary? summary;
  final List<PairwiseDebt> debts;
  final Map<String, String> memberNames;

  const MemberBalanceLedgerScreen({
    super.key,
    required this.groupId,
    required this.memberId,
    this.summary,
    this.debts = const [],
    this.memberNames = const {},
  });

  String _name(String id) => memberNames[id] ?? id;

  Widget _line(String label, int amount, {bool bold = false}) {
    final style = bold ? const TextStyle(fontWeight: FontWeight.bold) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        children: [
          Text(label, style: style),
          Text(formatUzs(amount, signed: true), style: style),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = summary;
    if (current == null ||
        current.groupId != groupId ||
        current.memberId != memberId) {
      return Scaffold(
        appBar: AppBar(title: const Text('Balance Ledger')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'This roommate is not in the group.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final net = current.netBalanceUzs;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final netColor = net > 0
        ? (isDark ? Colors.green.shade200 : Colors.green.shade800)
        : net < 0
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.onSurface;
    final netLabel = net > 0 ? 'To receive' : (net < 0 ? 'To pay' : 'Settled');
    final memberDebts = debts
        .where(
          (debt) =>
              debt.groupId == groupId &&
              (debt.fromMemberId == memberId || debt.toMemberId == memberId),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(current.memberName), centerTitle: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(netLabel, style: TextStyle(color: netColor)),
            Text(
              formatUzs(net, signed: true),
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: netColor, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _line('Total paid for expenses', current.totalPaidUzs),
                    _line('Share of expenses', -current.totalShareUzs),
                    _line('Repayments sent', current.repaymentsSentUzs),
                    _line(
                      'Repayments received',
                      -current.repaymentsReceivedUzs,
                    ),
                    const Divider(),
                    _line('Net balance', net, bold: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Direct debts',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (memberDebts.isEmpty)
              const Text('No direct debts. Settled with everyone.')
            else
              for (final debt in memberDebts)
                Card(
                  child: ListTile(
                    title: Text(
                      '${_name(debt.fromMemberId)} owes '
                      '${_name(debt.toMemberId)}',
                    ),
                    subtitle: Text(formatUzs(debt.amountUzs)),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
