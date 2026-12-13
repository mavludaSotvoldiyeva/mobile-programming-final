import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/ai_suggestion.dart';
import '../../state/ai_settings_provider.dart';
import '../widgets/ai_state_widgets.dart';

/// Screen 33 - shared To-Buy list saved on the phone; a bought item becomes an expense in 1 tap.
class ShoppingChecklistScreen extends ConsumerStatefulWidget {
  const ShoppingChecklistScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<ShoppingChecklistScreen> createState() => _ShoppingChecklistScreenState();
}

class _ShoppingChecklistScreenState extends ConsumerState<ShoppingChecklistScreen> {
  final _formKey = GlobalKey<FormState>();
  final _itemController = TextEditingController();

  ChecklistNotifier get _checklist => ref.read(checklistProvider(widget.groupId).notifier);

  @override
  void dispose() {
    _itemController.dispose();
    super.dispose();
  }

  void _addItem() {
    if (!_formKey.currentState!.validate()) return;
    _checklist.addItem(_itemController.text);
    _itemController.clear();
  }

  /// Opens Mavluda's Add Expense form with the item name filled in.
  void _toExpense(ChecklistItem item) {
    context.push(Uri(
      path: '/groups/${widget.groupId}/expenses/add',
      queryParameters: {'title': item.title, 'category': 'Groceries'},
    ).toString());
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(checklistProvider(widget.groupId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping Checklist'),
        actions: [
          IconButton(
            tooltip: 'Remove bought items',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () => _checklist.clearBought(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _itemController,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _addItem(),
                      decoration: const InputDecoration(labelText: 'Add item, e.g. Milk', border: OutlineInputBorder()),
                      validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter an item name' : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(onPressed: _addItem, icon: const Icon(Icons.add)),
                ],
              ),
            ),
          ),
          Expanded(
            child: switch (items) {
              AsyncData(:final value) when value.isEmpty => const Center(
                  child: AiEmptyHint(
                    icon: Icons.shopping_basket_outlined,
                    message: 'The To-Buy list is empty.\nAdd milk, bread, soap...',
                  ),
                ),
              AsyncData(:final value) => ListView(
                  children: [
                    for (final item in value)
                      CheckboxListTile(
                        value: item.isBought,
                        onChanged: (_) => _checklist.toggleBought(item.id),
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          item.title,
                          style: item.isBought ? const TextStyle(decoration: TextDecoration.lineThrough) : null,
                        ),
                        secondary: item.isBought
                            ? TextButton.icon(
                                onPressed: () => _toExpense(item),
                                icon: const Icon(Icons.receipt_long),
                                label: const Text('Expense'),
                              )
                            : IconButton(
                                tooltip: 'Remove',
                                icon: const Icon(Icons.close),
                                onPressed: () => _checklist.removeItem(item.id),
                              ),
                      ),
                  ],
                ),
              AsyncError(:final error) => Center(
                  child: AiErrorRetry(error: error, onRetry: () => ref.invalidate(checklistProvider(widget.groupId))),
                ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}
