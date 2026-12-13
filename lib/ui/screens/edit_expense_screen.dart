import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/expense.dart';
import '../../models/roommate.dart';

class EditExpenseScreen extends StatefulWidget {
  final String groupId;
  final String expenseId;
  final Expense? initialExpense;
  final List<Roommate> roommates;
  final ValueChanged<Expense>? onExpenseUpdated;

  const EditExpenseScreen({
    super.key,
    required this.groupId,
    required this.expenseId,
    this.initialExpense,
    this.roommates = const [],
    this.onExpenseUpdated,
  });

  @override
  State<EditExpenseScreen> createState() => _EditExpenseScreenState();
}

class _EditExpenseScreenState extends State<EditExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _amountController;

  late ExpenseCategory _selectedCategory;
  String? _paidById;
  late Set<String> _selectedRoommateIds;
  String? _participantError;

  @override
  void initState() {
    super.initState();
    final expense = widget.initialExpense;
    if (expense != null) {
      _titleController = TextEditingController(text: expense.title);
      _amountController = TextEditingController(
        text: expense.amountUzs.toString(),
      );
      _selectedCategory = expense.category;
      _paidById = expense.paidBy;
      _selectedRoommateIds = Set<String>.from(expense.sharedWith);
    } else {
      _titleController = TextEditingController();
      _amountController = TextEditingController();
      _selectedCategory = ExpenseCategory.groceries;
      _selectedRoommateIds = {};
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _updateExpense() {
    final isFormValid = _formKey.currentState?.validate() ?? false;
    setState(() {
      _participantError = _selectedRoommateIds.isEmpty
          ? 'Select at least 1 roommate to split with'
          : null;
    });

    final existing = widget.initialExpense;
    if (!isFormValid ||
        _selectedRoommateIds.isEmpty ||
        _paidById == null ||
        existing == null) {
      return;
    }

    final updated = Expense(
      id: existing.id,
      groupId: widget.groupId,
      title: _titleController.text.trim(),
      amountUzs: int.parse(_amountController.text.trim()),
      category: _selectedCategory,
      paidBy: _paidById!,
      sharedWith: _selectedRoommateIds.toList(),
      createdAt: existing.createdAt,
    );

    widget.onExpenseUpdated?.call(updated);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/groups/${widget.groupId}/expenses/${widget.expenseId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.initialExpense == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Expense')),
        body: const Center(child: Text('Expense not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Expense')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Expense Title',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Title is required';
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
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Amount is required';
                }
                final parsed = int.tryParse(value.trim());
                if (parsed == null || parsed <= 0) {
                  return 'Enter a valid amount greater than 0 UZS';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<ExpenseCategory>(
              initialValue: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: ExpenseCategory.values
                  .map(
                    (cat) => DropdownMenuItem(
                      value: cat,
                      child: Text(cat.name[0].toUpperCase() + cat.name.substring(1)),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedCategory = val);
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _paidById,
              decoration: const InputDecoration(
                labelText: 'Paid By',
                border: OutlineInputBorder(),
              ),
              items: widget.roommates
                  .map((m) => DropdownMenuItem(value: m.id, child: Text(m.name)))
                  .toList(),
              onChanged: (val) => setState(() => _paidById = val),
              validator: (val) => val == null ? 'Select who paid' : null,
            ),
            const SizedBox(height: 20),
            Text(
              'Share With',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            ...widget.roommates.map((member) {
              return CheckboxListTile(
                value: _selectedRoommateIds.contains(member.id),
                title: Text(member.name),
                contentPadding: EdgeInsets.zero,
                onChanged: (checked) {
                  setState(() {
                    if (checked == true) {
                      _selectedRoommateIds.add(member.id);
                    } else {
                      _selectedRoommateIds.remove(member.id);
                    }
                  });
                },
              );
            }),
            if (_participantError != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _participantError!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _updateExpense,
              child: const Text('Update Expense'),
            ),
          ],
        ),
      ),
    );
  }
}