import 'package:flutter/material.dart';

import '../../models/repayment.dart';
import '../widgets/balance_badge.dart';

/// Screen 15: Nurlan's initial group balance overview.
/// The future Riverpod layer supplies summaries derived from ledger records.
class BalancesOverviewScreen extends StatelessWidget {
  static const String routePath = '/groups/:groupId/balances';

  final String groupId;
  final List<BalanceSummary> balances;
  final ValueChanged<String>? onMemberTap;

  const BalancesOverviewScreen({
    super.key,
    required this.groupId,
    this.balances = const [],
    this.onMemberTap,
  });

  @override
  Widget build(BuildContext context) {
    final groupBalances = balances
        .where((balance) => balance.groupId == groupId)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Balances'), centerTitle: true),
      body: SafeArea(
        child: groupBalances.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No roommate balances yet.\n'
                    'Add roommates to this group to get started.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Positive balances are money to receive. '
                    'Negative balances are money to pay. '
                    'Payments happen outside SplitSplit.',
                  ),
                  const SizedBox(height: 16),
                  for (final balance in groupBalances)
                    _buildBalanceCard(context, balance),
                ],
              ),
      ),
    );
  }

  Widget _buildBalanceCard(BuildContext context, BalanceSummary balance) {
    final net = balance.netBalanceUzs;
    final color = BalanceBadge.colorFor(context, net);
    final label = net > 0 ? 'To receive' : (net < 0 ? 'To pay' : 'Settled');

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(balance.memberName),
        // Stack the amount under the name so long names and text scaling fit.
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: color)),
            const SizedBox(height: 4),
            BalanceBadge(amountUzs: net),
          ],
        ),
        trailing: onMemberTap == null ? null : const Icon(Icons.chevron_right),
        onTap: onMemberTap == null
            ? null
            : () => onMemberTap!(balance.memberId),
      ),
    );
  }
}
