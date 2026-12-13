import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/group.dart';
import '../widgets/uzs_format.dart';

/// Displays archived apartment groups with options to restore them back to
/// active groups or permanently delete them.
class GroupArchiveScreen extends StatelessWidget {
  static const String routePath = '/groups/archived';

  final List<Group> archivedGroups;
  final ValueChanged<String>? onRestoreGroup;
  final ValueChanged<String>? onDeleteGroup;

  const GroupArchiveScreen({
    super.key,
    this.archivedGroups = const [],
    this.onRestoreGroup,
    this.onDeleteGroup,
  });

  void _handleRestore(BuildContext context, Group group) {
    onRestoreGroup?.call(group.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Restored "${group.name}"')),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Group group) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Permanently Delete Group?'),
        content: Text(
          'Deleting "${group.name}" removes the apartment group and its '
          'activity history permanently. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    onDeleteGroup?.call(group.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Deleted "${group.name}"')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = archivedGroups.where((g) => g.isArchived).toList();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Archived Groups'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: items.isEmpty
            ? _buildEmptyState(context)
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final group = items[index];
                  final subtitleText = group.flatNumber.isNotEmpty
                      ? '${group.flatNumber} • ${group.memberCount} roommates'
                      : '${group.memberCount} roommates';

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                backgroundColor: colorScheme.secondaryContainer,
                                child: Icon(
                                  Icons.archive_outlined,
                                  color: colorScheme.onSecondaryContainer,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      group.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      subtitleText,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                    if (group.description.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        group.description,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Total spent: ${formatUzs(group.totalSpentUzs)} • '
                            'Budget: ${formatUzs(group.monthlyBudgetUzs)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.tonalIcon(
                                  onPressed: () =>
                                      _handleRestore(context, group),
                                  icon: const Icon(Icons.unarchive_outlined),
                                  label: const Text('Restore'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: colorScheme.error,
                                  ),
                                  onPressed: () =>
                                      _confirmDelete(context, group),
                                  icon:
                                      const Icon(Icons.delete_forever_outlined),
                                  label: const Text('Delete'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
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
              Icons.archive_outlined,
              size: 72,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'No Archived Apartment Groups',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Past-semester or archived shared flats will appear here so '
              'you can restore or remove them anytime.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                if (GoRouter.maybeOf(context) != null) {
                  context.go('/groups');
                }
              },
              icon: const Icon(Icons.apartment_outlined),
              label: const Text('Back to Active Groups'),
            ),
          ],
        ),
      ),
    );
  }
}
