
import 'package:flutter/material.dart';

import '../../models/roommate.dart';

/// Screen 22: Displays all roommates in an apartment group,
/// with a search box that filters by name, Telegram username or room.
/// Owned by Member 4 (Dilnavoz Sultonova).
class MembersListScreen extends StatefulWidget {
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
  State<MembersListScreen> createState() => _MembersListScreenState();
}

class _MembersListScreenState extends State<MembersListScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final roommates = widget.roommates;
    final visible = filterRoommates(roommates, _query);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Roommates'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: roommates.isEmpty
            ? _buildEmptyState(context)
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search by name, @username or room',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (value) => setState(() => _query = value),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _query.trim().isEmpty
                            ? roommateCountText(roommates.length)
                            : '${visible.length} of '
                                '${roommateCountText(roommates.length)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                  Expanded(
                    child: visible.isEmpty
                        ? const Center(child: Text('No roommates match your search'))
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                            itemCount: visible.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) =>
                                _buildRoommateCard(context, visible[index]),
                          ),
                  ),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onAddMember,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Member'),
      ),
    );
  }

  Widget _buildRoommateCard(BuildContext context, Roommate roommate) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colorScheme.primaryContainer,
          child: Text(
            roommate.name.isNotEmpty ? roommate.name[0].toUpperCase() : '?',
            style: TextStyle(
              color: colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          roommate.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (roommate.telegramUsername.isNotEmpty)
              Text('@${roommate.telegramUsername}'),
            if (roommate.roomNote.isNotEmpty) Text(roommate.roomNote),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
        onTap: () => widget.onRoommateTap?.call(roommate),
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
            Icon(Icons.group_outlined, size: 72, color: colorScheme.primary),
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
              onPressed: widget.onAddMember,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Add First Member'),
            ),
          ],
        ),
      ),
    );
  }
}

/// "1 roommate" or "4 roommates".
String roommateCountText(int count) =>
    count == 1 ? '1 roommate' : '$count roommates';

/// Keeps roommates whose name, Telegram username or room note contains
/// [query] (case-insensitive). An empty query keeps everyone.
List<Roommate> filterRoommates(List<Roommate> roommates, String query) {
  final q = query.trim().toLowerCase().replaceFirst('@', '');
  if (q.isEmpty) return roommates;
  return roommates.where((r) {
    return r.name.toLowerCase().contains(q) ||
        r.telegramUsername.toLowerCase().contains(q) ||
        r.roomNote.toLowerCase().contains(q);
  }).toList();
}
