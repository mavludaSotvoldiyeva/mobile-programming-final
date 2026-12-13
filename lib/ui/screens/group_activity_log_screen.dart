import 'package:flutter/material.dart';

import '../../models/group.dart';
import '../widgets/uzs_format.dart';

/// Displays a chronological audit feed of actions inside an apartment group,
/// with type filters and an empty state when no activity has been recorded.
class GroupActivityLogScreen extends StatefulWidget {
  static const String routePath = '/groups/:groupId/activity';

  final String groupId;
  final String? groupName;
  final List<ActivityLogItem> activities;

  const GroupActivityLogScreen({
    super.key,
    required this.groupId,
    this.groupName,
    this.activities = const [],
  });

  @override
  State<GroupActivityLogScreen> createState() => _GroupActivityLogScreenState();
}

class _GroupActivityLogScreenState extends State<GroupActivityLogScreen> {
  String _selectedType = 'all';

  static const List<({String value, String label})> _filterOptions = [
    (value: 'all', label: 'All'),
    (value: 'group', label: 'Group'),
    (value: 'expense', label: 'Expenses'),
    (value: 'member', label: 'Members'),
    (value: 'repayment', label: 'Repayments'),
  ];

  IconData _iconForType(String type) {
    switch (type) {
      case 'expense':
        return Icons.receipt_long_outlined;
      case 'member':
        return Icons.person_add_alt_1_outlined;
      case 'repayment':
        return Icons.payments_outlined;
      default:
        return Icons.apartment_outlined;
    }
  }

  String _labelForType(String type) {
    switch (type) {
      case 'expense':
        return 'Expense';
      case 'member':
        return 'Member';
      case 'repayment':
        return 'Repayment';
      default:
        return 'Group';
    }
  }

  ({Color background, Color foreground}) _badgeColors(
    ColorScheme colorScheme,
    String type,
  ) {
    switch (type) {
      case 'expense':
        return (
          background: colorScheme.primaryContainer,
          foreground: colorScheme.onPrimaryContainer,
        );
      case 'member':
        return (
          background: colorScheme.secondaryContainer,
          foreground: colorScheme.onSecondaryContainer,
        );
      case 'repayment':
        return (
          background: colorScheme.tertiaryContainer,
          foreground: colorScheme.onTertiaryContainer,
        );
      default:
        return (
          background: colorScheme.surfaceContainerHighest,
          foreground: colorScheme.onSurfaceVariant,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final groupActivities = widget.activities
        .where((item) => item.groupId == widget.groupId)
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    final filteredActivities = _selectedType == 'all'
        ? groupActivities
        : groupActivities
            .where((item) => item.type == _selectedType)
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity Log'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: groupActivities.isEmpty
            ? _buildEmptyState(context)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.groupName ?? 'Apartment Group',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${groupActivities.length} recorded '
                          '${groupActivities.length == 1 ? 'event' : 'events'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < _filterOptions.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(_filterOptions[i].label),
                            selected:
                                _selectedType == _filterOptions[i].value,
                            onSelected: (_) {
                              setState(() {
                                _selectedType = _filterOptions[i].value;
                              });
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: filteredActivities.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'No ${_labelForType(_selectedType).toLowerCase()} '
                                'activity yet',
                                style: Theme.of(context).textTheme.bodyLarge,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: filteredActivities.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final item = filteredActivities[index];
                              final colors = _badgeColors(colorScheme, item.type);

                              return Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  leading: CircleAvatar(
                                    backgroundColor: colors.background,
                                    child: Icon(
                                      _iconForType(item.type),
                                      color: colors.foreground,
                                    ),
                                  ),
                                  title: Text(
                                    item.message,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      '${formatDateTime(item.timestamp)} • '
                                      '${_labelForType(item.type)}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_rounded,
              size: 72,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'No Activity Recorded Yet',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Group updates, added expenses, roommate changes, and '
              'repayments will appear here in chronological order.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
