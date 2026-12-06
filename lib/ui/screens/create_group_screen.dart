import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/group.dart';

/// Validated form screen for creating a new shared apartment group in UZS.
class CreateGroupScreen extends StatefulWidget {
  static const String routePath = '/groups/create';

  final ValueChanged<Group>? onGroupCreated;

  const CreateGroupScreen({
    super.key,
    this.onGroupCreated,
  });

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _flatNumberController = TextEditingController();
  final _budgetController = TextEditingController();
  final _descriptionController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _flatNumberController.dispose();
    _budgetController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String? _validateGroupName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Apartment group name is required';
    }
    return null;
  }

  String? _validateFlatNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Flat or room number is required';
    }
    return null;
  }

  String? _validateBudgetUzs(String? value) {
    final cleaned = (value ?? '').replaceAll(',', '').replaceAll(' ', '');
    if (cleaned.isEmpty) {
      return 'Monthly budget in UZS is required';
    }
    final parsed = int.tryParse(cleaned);
    if (parsed == null || parsed <= 0) {
      return 'Enter a positive whole amount in UZS';
    }
    return null;
  }

  void _submitForm() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final cleanedBudget =
        _budgetController.text.replaceAll(',', '').replaceAll(' ', '');
    final newGroup = Group(
      id: 'group-${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      flatNumber: _flatNumberController.text.trim(),
      description: _descriptionController.text.trim(),
      monthlyBudgetUzs: int.parse(cleanedBudget),
      memberCount: 1,
      totalSpentUzs: 0,
      isArchived: false,
      createdAt: DateTime.now(),
    );

    widget.onGroupCreated?.call(newGroup);

    if (GoRouter.maybeOf(context) != null) {
      context.go('/groups');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Apartment Group'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Apartment Group Name',
                    hintText: 'e.g. Chilonzor Student Flat #42',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.apartment_outlined),
                  ),
                  validator: _validateGroupName,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _flatNumberController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Flat / Room Number',
                    hintText: 'e.g. Flat 42',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.door_front_door_outlined),
                  ),
                  validator: _validateFlatNumber,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _budgetController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Monthly Budget Target (UZS)',
                    hintText: 'e.g. 4000000',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                    suffixText: 'UZS',
                  ),
                  validator: _validateBudgetUzs,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    hintText: 'Notes about utilities, rent day, or semester',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _submitForm,
                  icon: const Icon(Icons.check_rounded),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text('Create Group'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
