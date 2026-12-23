import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../models/roommate.dart';

/// Screen 24: Contact card for one roommate, with links to their
/// balance ledger, the edit form, and a remove action.
/// Owned by Member 4 (Dilnavoz Sultonova).
class MemberProfileScreen extends StatelessWidget {
  static const String routePath = '/groups/:groupId/members/:memberId';

  final String groupId;
  final String memberId;
  final Roommate? roommate;

  /// Removes the roommate. When null (e.g. the signed-in user is not the
  /// group owner), the Remove button is hidden.
  final ValueChanged<String>? onRemoveMember;

  /// Unpaid debts this roommate still has in Settle Up (owing or owed).
  /// A roommate can only be removed when this is 0, otherwise Settle Up
  /// would show debts of a person who is no longer in the group.
  final int openDebtCount;

  const MemberProfileScreen({
    super.key,
    required this.groupId,
    required this.memberId,
    this.roommate,
    this.onRemoveMember,
    this.openDebtCount = 0,
  });

  /// Copies "@username" so it can be pasted into Telegram search.
  Future<void> _copyTelegram(BuildContext context, String username) async {
    await Clipboard.setData(ClipboardData(text: '@$username'));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('@$username copied')),
    );
  }

  /// Explains why [member] cannot be removed yet and offers Settle Up.
  Future<void> _showSettleUpFirst(BuildContext context, Roommate member) async {
    final debtsText =
        openDebtCount == 1 ? '1 unpaid debt' : '$openDebtCount unpaid debts';
    final openSettleUp = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Settle Up First'),
        content: Text(
          '${member.name} still has $debtsText in this group. '
          'Record the repayments in Settle Up, then remove them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Open Settle Up'),
          ),
        ],
      ),
    );
    if (openSettleUp == true &&
        context.mounted &&
        GoRouter.maybeOf(context) != null) {
      context.go('/groups/$groupId/settle-up');
    }
  }

  Future<void> _confirmRemove(BuildContext context, Roommate member) async {
    if (openDebtCount > 0) {
      await _showSettleUpFirst(context, member);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Roommate?'),
        content: Text(
          'Remove ${member.name} from this apartment group? '
          'Their past expenses stay in the history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    onRemoveMember?.call(member.id);

    if (GoRouter.maybeOf(context) != null) {
      context.go('/groups/$groupId/members');
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = roommate;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Roommate Profile'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: member == null
            ? _buildNotFound(context)
            : _buildProfile(context, member),
      ),
    );
  }

  Widget _buildProfile(BuildContext context, Roommate member) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: colorScheme.primaryContainer,
                  child: Text(
                    member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
                    style: textTheme.headlineMedium?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(member.name, style: textTheme.headlineSmall),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.alternate_email),
                title: const Text('Telegram'),
                subtitle: Text(
                  member.telegramUsername.isEmpty
                      ? 'Not set'
                      : '@${member.telegramUsername}',
                ),
                trailing: member.telegramUsername.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Copy Telegram username',
                        icon: const Icon(Icons.copy),
                        onPressed: () =>
                            _copyTelegram(context, member.telegramUsername),
                      ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.bed_outlined),
                title: const Text('Room / Bed'),
                subtitle: Text(
                  member.roomNote.isEmpty ? 'Not set' : member.roomNote,
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: const Text('Phone'),
                subtitle: Text(
                  member.phoneNote.isEmpty ? 'Not set' : member.phoneNote,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () =>
              context.go('/groups/$groupId/balances/${member.id}'),
          icon: const Icon(Icons.account_balance_wallet_outlined),
          label: const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text('View Balance Ledger'),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () =>
              context.go('/groups/$groupId/members/${member.id}/edit'),
          icon: const Icon(Icons.edit_outlined),
          label: const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text('Edit Roommate'),
          ),
        ),
        if (onRemoveMember != null) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _confirmRemove(context, member),
            style: OutlinedButton.styleFrom(
              foregroundColor: colorScheme.error,
            ),
            icon: const Icon(Icons.person_remove_outlined),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text('Remove from Group'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNotFound(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_off_outlined,
              size: 72,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Roommate Not Found',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text('No roommate with ID "$memberId" in this group.'),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => context.go('/groups/$groupId/members'),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back to Roommates'),
            ),
          ],
        ),
      ),
    );
  }
}
