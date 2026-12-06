import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/group.dart';

/// Validated form screen for editing an existing apartment group's details
/// or archiving/restoring it.
class EditGroupScreen extends StatefulWidget {
  static const String routePath = '/groups/:groupId/edit';

  final String groupId;
  final Group? initialGroup;
  final ValueChanged<Group>? onGroupUpdated;

  const EditGroupScreen({
    super.key,
    required this.groupId,
    this.initialGroup,
    this.onGroupUpdated,
  });

  @override
  State<EditGroupScreen> createState() => _EditGroupScreenState();
}

class _EditGroupScreenState extends State<EditGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _flatNumberController;
  late final TextEditingController _budgetController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    final group = widget.initialGroup;
    _nameController = TextEditingController(text: group?.name ?? '');
    _flatNumberController =
        TextEditingController(text: group?.flatNumber ?? '');
    _budgetController = TextEditingController(
      text: group != null ? group.monthlyBudgetUzs.toString() : '',
    );
    _descriptionController =
        TextEditingController(text: group?.description ?? '');
  }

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

  Group _baseGroup() {
    return widget.initialGroup ??
        Group(
          id: widget.groupId,
          name: '',
          flatNumber: '',
          monthlyBudgetUzs: 0,
          createdAt: DateTime.now(),
        );
  }

  void _saveChanges() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final cleanedBudget =
        _budgetController.text.replaceAll(',', '').replaceAll(' ', '');
    final updatedGroup = _baseGroup().copyWith(
      name: _nameController.text.trim(),
      flatNumber: _flatNumberController.text.trim(),
      description: _descriptionController.text.trim(),
      monthlyBudgetUzs: int.parse(cleanedBudget),
    );

    widget.onGroupUpdated?.call(updatedGroup);

    if (GoRouter.maybeOf(context) != null) {
      context.go('/groups/${widget.groupId}');
    }
  }

  void _toggleArchive() {
    final base = _baseGroup();
    final updatedGroup = base.copyWith(isArchived: !base.isArchived);
    widget.onGroupUpdated?.call(updatedGroup);

    if (GoRouter.maybeOf(context) != null) {
      context.go('/groups');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArchived = widget.initialGroup?.isArchived ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Apartment Group'),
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
                    labelText: 'Monthly Budget Limit (UZS)',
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
                    labelText: 'Description',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _saveChanges,
                  icon: const Icon(Icons.save_outlined),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text('Save Changes'),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _toggleArchive,
                  icon: Icon(
                    isArchived
                        ? Icons.unarchive_outlined
                        : Icons.archive_outlined,
                  ),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(isArchived ? 'Restore Group' : 'Archive Group'),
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
