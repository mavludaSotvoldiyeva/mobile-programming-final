import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/group.dart';

/// Displays active shared apartment groups with total UZS spending summaries
/// and quick entry points to create, inspect, or open archived groups.
class MyGroupsListScreen extends StatelessWidget {
  static const String routePath = '/groups';

  final List<Group> groups;
  final String searchQuery;
  final ValueChanged<String>? onSearchChanged;
  final int? totalActiveCount;
  final VoidCallback? onCreateGroup;
  final ValueChanged<Group>? onGroupTap;
  final VoidCallback? onOpenArchived;
  final VoidCallback? onJoinGroup;
  final VoidCallback? onRefresh;
  final VoidCallback? onSignOut;
  final String? currentUserLabel;

  const MyGroupsListScreen({
    super.key,
    this.groups = const [],
    this.searchQuery = '',
    this.onSearchChanged,
    this.totalActiveCount,
    this.onCreateGroup,
    this.onGroupTap,
    this.onOpenArchived,
    this.onJoinGroup,
    this.onRefresh,
    this.onSignOut,
    this.currentUserLabel,
  });

  String _formatUzs(int amount) {
    final digits = amount.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+$)'),
          (match) => '${match[1]},',
        );
    return '$digits UZS';
  }

  void _handleCreateGroup(BuildContext context) {
    if (onCreateGroup != null) {
      onCreateGroup!();
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.go('/groups/create');
    }
  }

  void _handleOpenGroup(BuildContext context, Group group) {
    if (onGroupTap != null) {
      onGroupTap!(group);
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.go('/groups/${group.id}');
    }
  }

  void _handleOpenArchived(BuildContext context) {
    if (onOpenArchived != null) {
      onOpenArchived!();
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.go('/groups/archived');
    }
  }

  void _handlePushRoute(BuildContext context, String path) {
    if (GoRouter.maybeOf(context) != null) {
      context.push(path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final activeGroups = groups.where((g) => !g.isArchived).toList();
    final overallActiveCount = totalActiveCount ?? activeGroups.length;
    final combinedSpentUzs = activeGroups.fold<int>(
      0,
      (sum, group) => sum + group.totalSpentUzs,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Apartment Groups'),
        centerTitle: true,
        actions: [
          if (onJoinGroup != null)
            IconButton(
              icon: const Icon(Icons.group_add_outlined),
              tooltip: 'Join by Code',
              onPressed: onJoinGroup,
            ),
          if (onRefresh != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: onRefresh,
            ),
          IconButton(
            icon: const Icon(Icons.archive_outlined),
            tooltip: 'Archived Groups',
            onPressed: () => _handleOpenArchived(context),
          ),
          IconButton(
            icon: const Icon(Icons.currency_exchange),
            tooltip: 'Currency Rates',
            onPressed: () => _handlePushRoute(context, '/currency-rates'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => _handlePushRoute(context, '/settings'),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'About & Guide',
            onPressed: () => _handlePushRoute(context, '/about'),
          ),
          if (onSignOut != null)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: currentUserLabel != null
                  ? 'Sign out ($currentUserLabel)'
                  : 'Sign out',
              onPressed: onSignOut,
            ),
        ],
      ),
      body: SafeArea(
        child: overallActiveCount == 0
            ? _buildEmptyState(context)
            : Column(
                children: [
                  if (onSearchChanged != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search apartment groups...',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: onSearchChanged,
                      ),
                    ),
                  Expanded(
                    child: activeGroups.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'No apartment groups match "$searchQuery"',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                            itemCount: activeGroups.length + 1,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return Card(
                                  color: colorScheme.primaryContainer,
                                  child: Padding(
                                    padding: const EdgeInsets.all(18),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${activeGroups.length} Active '
                                              '${activeGroups.length == 1 ? 'Apartment' : 'Apartments'}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                            const SizedBox(height: 4),
                                            const Text(
                                              'Combined spending tracked',
                                            ),
                                          ],
                                        ),
                                        Text(
                                          _formatUzs(combinedSpentUzs),
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }

                              final group = activeGroups[index - 1];
                              return Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        colorScheme.primaryContainer,
                                    child: Icon(
                                      Icons.home_work_outlined,
                                      color: colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                  title: Text(
                                    group.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          group.flatNumber.isNotEmpty
                                              ? '${group.flatNumber} • ${group.memberCount} roommates'
                                              : '${group.memberCount} roommates',
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Total spent: ${_formatUzs(group.totalSpentUzs)}',
                                          style: TextStyle(
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          'Budget: ${_formatUzs(group.monthlyBudgetUzs)}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => _handleOpenGroup(context, group),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _handleCreateGroup(context),
        icon: const Icon(Icons.add),
        label: const Text('New Group'),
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
              Icons.apartment_outlined,
              size: 72,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'No Active Apartment Groups',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Create a shared flat group to start splitting groceries, '
              'utilities, and rent in UZS with your roommates.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => _handleCreateGroup(context),
              icon: const Icon(Icons.add),
              label: const Text('New Group'),
            ),
            if (onJoinGroup != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: onJoinGroup,
                icon: const Icon(Icons.group_add_outlined),
                label: const Text('Join by Code'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
