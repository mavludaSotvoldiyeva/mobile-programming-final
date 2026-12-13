import 'package:flutter/material.dart';

import '../../models/repayment.dart';
import '../widgets/uzs_format.dart';

/// Screen 18: chronological list of repayments recorded in one group,
/// newest first, with an empty state when nothing was recorded yet.
class RepaymentHistoryScreen extends StatelessWidget {
  static const String routePath = '/groups/:groupId/repayments';

  final String groupId;
  final List<Repayment> repayments;
  final Map<String, String> memberNames;
  final ValueChanged<Repayment>? onRepaymentTap;

  const RepaymentHistoryScreen({
    super.key,
    required this.groupId,
    this.repayments = const [],
    this.memberNames = const {},
    this.onRepaymentTap,
  });

  String _name(String memberId) => memberNames[memberId] ?? memberId;

  @override
  Widget build(BuildContext context) {
    final groupRepayments =
        repayments.where((repayment) => repayment.groupId == groupId).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Scaffold(
      appBar: AppBar(title: const Text('Repayment History'), centerTitle: true),
      body: SafeArea(
        child: groupRepayments.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No repayments recorded yet.\n'
                    'Record one from the Settle Up screen.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: groupRepayments.length,
                itemBuilder: (context, index) {
                  final repayment = groupRepayments[index];
                  final method = repayment.methodNote.isEmpty
                      ? ''
                      : ' • ${repayment.methodNote}';
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.payments_outlined),
                      title: Text(
                        '${_name(repayment.fromMemberId)} paid '
                        '${_name(repayment.toMemberId)}',
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatUzs(repayment.amountUzs),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text('${formatDateTime(repayment.createdAt)}$method'),
                        ],
                      ),
                      trailing: onRepaymentTap == null
                          ? null
                          : const Icon(Icons.chevron_right),
                      onTap: onRepaymentTap == null
                          ? null
                          : () => onRepaymentTap!(repayment),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
