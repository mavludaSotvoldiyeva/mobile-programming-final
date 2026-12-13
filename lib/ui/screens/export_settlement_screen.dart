import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/repayment.dart';
import '../widgets/uzs_format.dart';

/// Screen 21: plain-text settlement summary that can be copied to Telegram.
class ExportSettlementScreen extends StatelessWidget {
  static const String routePath = '/groups/:groupId/settle-up/export';

  final String groupId;
  final String groupName;
  final List<BalanceSummary> balances;
  final List<PairwiseDebt> debts;
  final Map<String, String> memberNames;
  final DateTime? generatedAt;

  const ExportSettlementScreen({
    super.key,
    required this.groupId,
    this.groupName = 'Apartment group',
    this.balances = const [],
    this.debts = const [],
    this.memberNames = const {},
    this.generatedAt,
  });

  /// Builds the message text. Kept separate from the widget so it is easy
  /// to test and to read.
  static String buildText({
    required String groupName,
    required List<BalanceSummary> balances,
    required List<PairwiseDebt> debts,
    required Map<String, String> memberNames,
    required DateTime generatedAt,
  }) {
    String name(String id) => memberNames[id] ?? id;
    final lines = <String>[
      'SplitSplit settlement: $groupName',
      'Generated: ${formatDateTime(generatedAt)}',
      '',
      'Net balances:',
    ];
    for (final balance in balances) {
      final net = balance.netBalanceUzs;
      final status = net > 0 ? 'to receive' : (net < 0 ? 'to pay' : 'settled');
      lines.add(
        '- ${balance.memberName}: ${formatUzs(net, signed: true)} ($status)',
      );
    }
    lines
      ..add('')
      ..add('Who pays whom:');
    if (debts.isEmpty) {
      lines.add('Everyone is settled up.');
    } else {
      for (final debt in debts) {
        lines.add(
          '- ${name(debt.fromMemberId)} pays ${name(debt.toMemberId)} '
          '${formatUzs(debt.amountUzs)}',
        );
      }
    }
    lines
      ..add('')
      ..add('Payments happen outside SplitSplit (cash, Click or Payme).');
    return lines.join('\n');
  }

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied. Paste it into Telegram.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groupBalances = balances.where((b) => b.groupId == groupId).toList();
    final groupDebts = debts.where((d) => d.groupId == groupId).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Export Settlement'), centerTitle: true),
      body: SafeArea(
        child: groupBalances.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No roommates in this group yet.\nNothing to export.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : Builder(
                builder: (context) {
                  final text = buildText(
                    groupName: groupName,
                    balances: groupBalances,
                    debts: groupDebts,
                    memberNames: memberNames,
                    generatedAt: generatedAt ?? DateTime.now(),
                  );
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: SelectableText(text),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => _copy(context, text),
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy for Telegram'),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}
