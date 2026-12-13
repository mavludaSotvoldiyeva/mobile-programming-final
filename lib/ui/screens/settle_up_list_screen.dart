import 'package:flutter/material.dart';

import '../../models/repayment.dart';
import '../widgets/uzs_format.dart';

/// Screen 16: lists direct debts between roommates ("B owes A 50,000 UZS").
/// Tapping a debt opens the repayment form pre-filled with that debt.
class SettleUpListScreen extends StatelessWidget {
  static const String routePath = '/groups/:groupId/settle-up';

  final String groupId;
  final List<PairwiseDebt> debts;
  final Map<String, String> memberNames;
  final VoidCallback? onRecordRepayment;
  final ValueChanged<PairwiseDebt>? onDebtTap;
  final VoidCallback? onOpenHistory;
  final VoidCallback? onExport;

  const SettleUpListScreen({
    super.key,
    required this.groupId,
    this.debts = const [],
    this.memberNames = const {},
    this.onRecordRepayment,
    this.onDebtTap,
    this.onOpenHistory,
    this.onExport,
  });

  String _name(String memberId) => memberNames[memberId] ?? memberId;

  @override
  Widget build(BuildContext context) {
    final groupDebts = debts.where((debt) => debt.groupId == groupId).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settle Up'),
        centerTitle: true,
        actions: [
          if (onOpenHistory != null)
            IconButton(
              icon: const Icon(Icons.history),
              tooltip: 'Repayment history',
              onPressed: onOpenHistory,
            ),
          if (onExport != null)
            IconButton(
              icon: const Icon(Icons.ios_share),
              tooltip: 'Export for Telegram',
              onPressed: onExport,
            ),
        ],
      ),
      body: SafeArea(
        child: groupDebts.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Everyone is settled up.\nNo roommate owes anyone money.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  const Text(
                    'Tap a debt to record its repayment. '
                    'Money is paid outside SplitSplit (cash, Click or Payme).',
                  ),
                  const SizedBox(height: 16),
                  for (final debt in groupDebts)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.arrow_forward),
                        title: Text(
                          '${_name(debt.fromMemberId)} owes '
                          '${_name(debt.toMemberId)}',
                        ),
                        subtitle: Text(
                          formatUzs(debt.amountUzs),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        trailing: onDebtTap == null
                            ? null
                            : const Icon(Icons.chevron_right),
                        onTap: onDebtTap == null
                            ? null
                            : () => onDebtTap!(debt),
                      ),
                    ),
                ],
              ),
      ),
      floatingActionButton: onRecordRepayment == null
          ? null
          : FloatingActionButton.extended(
              onPressed: onRecordRepayment,
              icon: const Icon(Icons.payments_outlined),
              label: const Text('Record Repayment'),
            ),
    );
  }
}
