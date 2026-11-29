
import 'package:flutter/material.dart';

import '../../models/roommate.dart';

/// Screen 22: Displays all roommates in an apartment group.
/// Owned by Member 4 (Dilnavoz Sultonova).
class MembersListScreen extends StatelessWidget {
  static const String routePath = '/groups/:groupId/members';

  final String groupId;
  final List<Roommate> roommates;
  final VoidCallback? onAddMember;
  final ValueChanged<Roommate>? onRoommateTap;

  const MembersListScreen({
    super.key,
    required this.groupId,
    this.roommates = const [],
    this.onAddMember,
    this.onRoommateTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Roommates'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: roommates.isEmpty
            ? _buildEmptyState(context)
            : ListView.separated(
                padding: const EdgeInsets.all(16.0),
                itemCount: roommates.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final roommate = roommates[index];

                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: colorScheme.primaryContainer,
                        child: Text(
                          roommate.name.isNotEmpty
                              ? roommate.name[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        roommate.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (roommate.telegramUsername.isNotEmpty)
                            Text(
                              '@${roommate.telegramUsername}',
                            ),
                          if (roommate.roomNote.isNotEmpty)
                            Text(roommate.roomNote),
                        ],
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                      ),
                      onTap: () => onRoommateTap?.call(roommate),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onAddMember,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Member'),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.group_outlined,
              size: 72,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'No Roommates Yet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Add your apartment roommates to start '
              'managing shared expenses together.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAddMember,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Add First Member'),
            ),
          ],
        ),
      ),
    );
  }
}
