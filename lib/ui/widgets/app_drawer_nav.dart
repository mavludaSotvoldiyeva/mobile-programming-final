import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Navigation drawer that reaches every section of SplitSplit.
/// Pass [groupId] to also list that flat's modules.
class AppDrawerNav extends StatelessWidget {
  const AppDrawerNav({super.key, this.groupId});

  final String? groupId;

  @override
  Widget build(BuildContext context) {
    final id = groupId;
    return Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            const ListTile(
              title: Text('SplitSplit', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              subtitle: Text('Shared flat expenses in UZS'),
            ),
            const Divider(),
            _link(context, Icons.home_outlined, 'My groups', '/groups'),
            _link(context, Icons.archive_outlined, 'Archived groups', '/groups/archived'),
            if (id != null) ...[
              const Divider(),
              _link(context, Icons.dashboard_outlined, 'Dashboard', '/groups/$id'),
              _link(context, Icons.receipt_long, 'Expenses', '/groups/$id/expenses'),
              _link(context, Icons.balance, 'Balances', '/groups/$id/balances'),
              _link(context, Icons.handshake, 'Settle up', '/groups/$id/settle-up'),
              _link(context, Icons.group_outlined, 'Roommates', '/groups/$id/members'),
              _link(context, Icons.auto_awesome, 'AI assistant', '/groups/$id/ai'),
              _link(context, Icons.checklist, 'Shopping checklist', '/groups/$id/checklist'),
            ],
            const Divider(),
            _link(context, Icons.currency_exchange, 'Currency rates', '/currency-rates'),
            _link(context, Icons.calculate_outlined, 'Currency converter', '/currency-converter'),
            _link(context, Icons.settings_outlined, 'Settings', '/settings'),
            _link(context, Icons.info_outline, 'About & guide', '/about'),
          ],
        ),
      ),
    );
  }

  Widget _link(BuildContext context, IconData icon, String label, String location) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      onTap: () {
        final router = GoRouter.of(context);
        Navigator.of(context).pop(); // close the drawer
        if (location == '/groups') {
          router.go(location);
        } else {
          router.push(location);
        }
      },
    );
  }
}
