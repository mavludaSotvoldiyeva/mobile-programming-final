import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/repayment.dart';
import '../../models/roommate.dart';
import '../../state/balance_provider.dart';
import '../widgets/uzs_format.dart';

/// Screen 17: validated form that records a repayment made outside the app.
/// The amount must be a whole positive UZS value and cannot be larger than
/// what the payer currently owes the receiver.
class RecordRepaymentScreen extends StatefulWidget {
  static const String routePath = '/groups/:groupId/settle-up/record';
  static const List<String> methods = ['Cash', 'Click', 'Payme'];

  final String groupId;
  final List<Roommate> roommates;
  final List<PairwiseDebt> debts;
  final String? initialFromId;
  final String? initialToId;
  final String? lockedFromId;
  final int? initialAmountUzs;
  final ValueChanged<Repayment>? onRepaymentRecorded;

  const RecordRepaymentScreen({
    super.key,
    required this.groupId,
    this.roommates = const [],
    this.debts = const [],
    this.initialFromId,
    this.initialToId,
    this.lockedFromId,
    this.initialAmountUzs,
    this.onRepaymentRecorded,
  });

  @override
  State<RecordRepaymentScreen> createState() => _RecordRepaymentScreenState();
}

class _RecordRepaymentScreenState extends State<RecordRepaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  String? _fromId;
  String? _toId;
  String _method = RecordRepaymentScreen.methods.first;

  List<Roommate> get _members =>
      widget.roommates.where((r) => r.groupId == widget.groupId).toList();

  @override
  void initState() {
    super.initState();
    // Ignore route arguments that do not belong to this group.
    final ids = _members.map((r) => r.id).toSet();
    final locked = widget.lockedFromId;
    if (locked != null && ids.contains(locked)) {
      _fromId = locked;
    } else if (ids.contains(widget.initialFromId)) {
      _fromId = widget.initialFromId;
    }
    if (ids.contains(widget.initialToId)) _toId = widget.initialToId;
    final amount = widget.initialAmountUzs;
    if (amount != null && amount > 0) _amountController.text = '$amount';
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String _name(String id) {
    for (final roommate in _members) {
      if (roommate.id == id) return roommate.name;
    }
    return id;
  }

  String? _validateAmount(String? value) {
    // Accept "50000", "50 000" and "50,000".
    final text = (value ?? '').replaceAll(RegExp(r'[\s,]'), '');
    if (text.isEmpty) return 'Amount is required';
    if (!RegExp(r'^\d+$').hasMatch(text)) {
      return 'Enter a whole number of UZS';
    }
    final amount = int.tryParse(text);
    if (amount == null || amount <= 0) {
      return 'Amount must be greater than 0 UZS';
    }
    final from = _fromId;
    final to = _toId;
    if (from == null || to == null || from == to) return null;
    final owed = debtBetween(widget.debts, from, to);
    if (owed == 0) return '${_name(from)} does not owe ${_name(to)} anything';
    if (amount > owed) {
      return '${_name(from)} owes ${_name(to)} only ${formatUzs(owed)}';
    }
    return null;
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amountText = _amountController.text.replaceAll(RegExp(r'[\s,]'), '');
    final now = DateTime.now();
    final repayment = Repayment(
      id: 'rep-${now.microsecondsSinceEpoch}',
      groupId: widget.groupId,
      fromMemberId: _fromId!,
      toMemberId: _toId!,
      amountUzs: int.parse(amountText),
      methodNote: _method,
      createdAt: now,
    );
    try {
      widget.onRepaymentRecorded?.call(repayment);
    } on ArgumentError catch (error) {
      // The ledger refused it, e.g. the debt changed while the form was open.
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${error.message}')));
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/groups/${widget.groupId}/settle-up');
    }
  }

  @override
  Widget build(BuildContext context) {
    final memberItems = [
      for (final roommate in _members)
        DropdownMenuItem(value: roommate.id, child: Text(roommate.name)),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Record Repayment')),
      body: SafeArea(
        child: _members.length < 2
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'At least 2 roommates are needed to record a repayment.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'Record money already paid in cash, Click or Payme. '
                      'SplitSplit does not transfer money.',
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _fromId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Payer (who paid)',
                        border: OutlineInputBorder(),
                      ),
                      items: memberItems,
                      onChanged: widget.lockedFromId != null
                          ? null
                          : (value) => setState(() => _fromId = value),
                      validator: (value) =>
                          value == null ? 'Select who paid' : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _toId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Receiver (who got the money)',
                        border: OutlineInputBorder(),
                      ),
                      items: memberItems,
                      onChanged: (value) => setState(() => _toId = value),
                      validator: (value) {
                        if (value == null) return 'Select who received it';
                        if (value == _fromId) {
                          return 'Payer and receiver must be different';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Amount (UZS)',
                        border: OutlineInputBorder(),
                      ),
                      validator: _validateAmount,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _method,
                      decoration: const InputDecoration(
                        labelText: 'Payment method',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final method in RecordRepaymentScreen.methods)
                          DropdownMenuItem(value: method, child: Text(method)),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _method = value);
                      },
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _save,
                      child: const Text('Save Repayment'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
