import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'data/supabase/backend_client.dart';
import 'models/ai_suggestion.dart' show AdvisorInput, AdvisorExpense;
import 'models/expense.dart';
import 'models/repayment.dart';
import 'models/roommate.dart';
import 'state/auth_provider.dart';
import 'state/balance_provider.dart';
import 'state/expense_provider.dart';
import 'state/group_provider.dart';
import 'state/member_api_provider.dart';
import 'ui/screens/about_and_guide_screen.dart';
import 'ui/screens/add_expense_screen.dart';
import 'ui/screens/add_member_screen.dart';
import 'ui/screens/ai_assistant_hub_screen.dart';
import 'ui/screens/ai_budget_advisor_screen.dart';
import 'ui/screens/ai_saved_insights_screen.dart';
import 'ui/screens/ai_telegram_parser_screen.dart';
import 'ui/screens/app_settings_screen.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/screens/shopping_checklist_screen.dart';
import 'ui/screens/balances_overview_screen.dart';
import 'ui/screens/create_group_screen.dart';
import 'ui/screens/currency_converter_screen.dart';
import 'ui/screens/currency_rates_api_screen.dart';
import 'ui/screens/edit_expense_screen.dart';
import 'ui/screens/edit_group_screen.dart';
import 'ui/screens/edit_member_screen.dart';
import 'ui/screens/expense_detail_screen.dart';
import 'ui/screens/expense_list_screen.dart';
import 'ui/screens/expense_templates_api_screen.dart';
import 'ui/screens/export_settlement_screen.dart';
import 'ui/screens/group_activity_log_screen.dart';
import 'ui/screens/group_archive_screen.dart';
import 'ui/screens/group_dashboard_screen.dart';
import 'ui/screens/member_balance_ledger_screen.dart';
import 'ui/screens/member_profile_screen.dart';
import 'ui/screens/members_list_screen.dart';
import 'ui/screens/my_groups_list_screen.dart';
import 'ui/screens/record_repayment_screen.dart';
import 'ui/screens/repayment_detail_screen.dart';
import 'ui/screens/repayment_history_screen.dart';
import 'ui/screens/settle_up_list_screen.dart';
import 'ui/screens/welcome_splash_screen.dart';

import 'ui/screens/expense_category_screen.dart';
import 'ui/screens/expense_search_screen.dart';
import 'ui/screens/monthly_budget_screen.dart';
import 'ui/widgets/uzs_format.dart' show formatUzs;

// All domain data lives in Riverpod providers (groupProvider, memberProvider,
// expenseProvider, balanceProvider). When Supabase is configured, main.dart
// overrides their storage providers with Supabase-backed adapters.

Widget _ledgerView(Widget Function(BuildContext context, WidgetRef ref) build) {
  return _GroupScopeConsumer(builder: build);
}

String? _currentMemberId(WidgetRef ref, String groupId) {
  final user = ref.watch(authProvider).user;
  return user == null ? null : memberIdForUser(groupId, user.id);
}

bool _isCurrentUserGroupOwner(WidgetRef ref, String groupId) {
  final auth = ref.watch(authProvider);
  if (!auth.backendEnabled) return true;
  final group = ref.watch(groupProvider).findGroupById(groupId);
  if (group == null || group.ownerId.isEmpty) return true;
  return group.ownerId == auth.user?.id;
}

/// Roommates of [groupId]; when signed in, places the current user first so
/// AddExpenseScreen defaults "Paid By" to them.
List<Roommate> _groupRoommates(WidgetRef ref, String groupId) {
  final list = roommatesInGroup(ref.watch(memberProvider), groupId);
  final myId = _currentMemberId(ref, groupId);
  if (myId == null) return list;
  final mine = list.where((r) => r.id == myId).toList();
  final others = list.where((r) => r.id != myId).toList();
  return [...mine, ...others];
}

Map<String, String> _memberNames(WidgetRef ref, String groupId) => {
  for (final roommate in _groupRoommates(ref, groupId))
    roommate.id: roommate.name,
};

String _memberNameById(WidgetRef ref, String groupId, String memberId) {
  for (final roommate in roommatesInGroup(ref.read(memberProvider), groupId)) {
    if (roommate.id == memberId) return roommate.name;
  }
  return memberId;
}

/// Keeps the group's memberCount in sync after a roommate change.
void _syncMemberCount(WidgetRef ref, String groupId) {
  final count = roommatesInGroup(ref.read(memberProvider), groupId).length;
  ref
      .read(groupProvider.notifier)
      .updateGroupTotals(groupId: groupId, memberCount: count);
}

List<PairwiseDebt> _groupDebts(
  WidgetRef ref,
  String groupId,
  List<Repayment> repayments,
) => calculatePairwiseDebts(
  groupId: groupId,
  expenses: ref.watch(expenseProvider),
  repayments: repayments,
);

List<BalanceSummary> _groupBalances(
  WidgetRef ref,
  String groupId,
  List<Repayment> repayments,
) => calculateBalances(
  groupId: groupId,
  roommates: ref.watch(memberProvider),
  expenses: ref.watch(expenseProvider),
  repayments: repayments,
);

Expense? _findExpense(List<Expense> expenses, String expenseId) {
  for (final expense in expenses) {
    if (expense.id == expenseId) return expense;
  }
  return null;
}

final GoRouter appRouter = createAppRouter();

GoRouter createAppRouter({
  String initialLocation = WelcomeSplashScreen.routePath,
  AuthState Function()? readAuth,
  Listenable? refreshListenable,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: readAuth == null
        ? null
        : (context, state) {
            final auth = readAuth();
            if (!auth.backendEnabled) return null;
            final path = state.uri.path;
            final isPublic = path == AuthScreen.routePath ||
                path == WelcomeSplashScreen.routePath ||
                path == AboutAndGuideScreen.routePath;
            if (!auth.isSignedIn && !isPublic) {
              return AuthScreen.routePath;
            }
            if (auth.isSignedIn &&
                (path == AuthScreen.routePath ||
                    path == WelcomeSplashScreen.routePath)) {
              return MyGroupsListScreen.routePath;
            }
            return null;
          },
    routes: [
      GoRoute(
        path: AuthScreen.routePath,
        name: 'login',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: WelcomeSplashScreen.routePath,
        name: 'welcome',
        builder: (context, state) => const WelcomeSplashScreen(),
      ),
      GoRoute(
        path: MyGroupsListScreen.routePath,
        name: 'groups',
        builder: (context, state) => _GroupScopeConsumer(
          builder: (context, ref) {
            final groupState = ref.watch(groupProvider);
            final expenses = ref.watch(expenseProvider);
            final members = ref.watch(memberProvider);
            final auth = ref.watch(authProvider);

            final syncedGroups = [
              for (final g in groupState.filteredActiveGroups)
                g.copyWith(
                  totalSpentUzs: expenses
                      .where((e) => e.groupId == g.id)
                      .fold<int>(0, (sum, e) => sum + e.amountUzs),
                  memberCount: () {
                    final count =
                        members.where((m) => m.groupId == g.id).length;
                    return count > 0 ? count : g.memberCount;
                  }(),
                ),
            ];

            return MyGroupsListScreen(
              groups: syncedGroups,
              totalActiveCount: groupState.activeGroups.length,
              searchQuery: groupState.searchQuery,
              onSearchChanged: (query) =>
                  ref.read(groupProvider.notifier).setSearchQuery(query),
              onCreateGroup: () => context.go('/groups/create'),
              onGroupTap: (group) => context.go('/groups/${group.id}'),
              onOpenArchived: () => context.go('/groups/archived'),
              onJoinGroup: !auth.backendEnabled
                  ? null
                  : () async {
                      final joined = await showJoinGroupDialog(context, ref);
                      if (joined != null && context.mounted) {
                        context.go('/groups/${joined.id}');
                      }
                    },
              onRefresh: !auth.backendEnabled
                  ? null
                  : () => ref.read(authProvider.notifier).refreshData(),
              onSignOut: !auth.backendEnabled
                  ? null
                  : () => unawaited(ref.read(authProvider.notifier).signOut()),
              currentUserLabel:
                  auth.user != null ? '@${auth.user!.username}' : null,
            );
          },
        ),
        routes: [
          GoRoute(
            path: 'create',
            name: 'create-group',
            builder: (context, state) => _GroupScopeConsumer(
              builder: (context, ref) => CreateGroupScreen(
                onGroupCreated: (newGroup) {
                  final auth = ref.read(authProvider);
                  if (auth.backendEnabled) {
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    unawaited(
                      ref
                          .read(authProvider.notifier)
                          .createGroup(newGroup)
                          .catchError((Object error) {
                        messenger?.showSnackBar(
                          SnackBar(
                            content: Text(
                              error.toString().replaceFirst('Exception: ', ''),
                            ),
                          ),
                        );
                        return newGroup;
                      }),
                    );
                  } else {
                    ref.read(groupProvider.notifier).addGroup(newGroup);
                  }
                },
              ),
            ),
          ),
          GoRoute(
            path: 'archived',
            name: 'archived-groups',
            builder: (context, state) => _GroupScopeConsumer(
              builder: (context, ref) {
                final archivedGroups =
                    ref.watch(groupProvider).archivedGroups;
                return GroupArchiveScreen(
                  archivedGroups: archivedGroups,
                  onRestoreGroup: (groupId) =>
                      ref.read(groupProvider.notifier).restoreGroup(groupId),
                  onDeleteGroup: (groupId) =>
                      ref.read(groupProvider.notifier).deleteGroup(groupId),
                );
              },
            ),
          ),
          GoRoute(
            path: ':groupId',
            name: 'group-dashboard',
            builder: (context, state) {
              final groupId = state.pathParameters['groupId']!;
              return _GroupScopeConsumer(
                builder: (context, ref) {
                  final group = ref.watch(groupProvider).findGroupById(groupId);
                  final auth = ref.watch(authProvider);
                  final repayments = ref.watch(balanceProvider);
                  final groupExpenses = ref
                      .watch(expenseProvider)
                      .where((e) => e.groupId == groupId)
                      .toList();
                  final totalSpent = groupExpenses.fold<int>(
                    0,
                    (sum, e) => sum + e.amountUzs,
                  );
                  final memberCount =
                      _groupRoommates(ref, groupId).length;
                  final displayGroup = group?.copyWith(
                    totalSpentUzs: totalSpent,
                    memberCount:
                        memberCount > 0 ? memberCount : group.memberCount,
                  );
                  final balances = _groupBalances(ref, groupId, repayments);
                  final targetMemberId = _currentMemberId(ref, groupId) ??
                      (groupId == 'chilonzor-flat-42' ? 'member-1' : null);
                  var userNet = 0;
                  if (targetMemberId != null) {
                    for (final b in balances) {
                      if (b.memberId == targetMemberId) {
                        userNet = b.netBalanceUzs;
                        break;
                      }
                    }
                  }
                  final isOwner = _isCurrentUserGroupOwner(ref, groupId);
                  return GroupDashboardScreen(
                    groupId: groupId,
                    group: displayGroup,
                    userNetBalanceUzs: userNet,
                    recentExpenses: groupExpenses,
                    isOwner: isOwner,
                    onAddMemberByUsername: (auth.backendEnabled && isOwner)
                        ? () => unawaited(
                              showAddMemberByUsernameDialog(
                                context,
                                ref,
                                groupId: groupId,
                              ),
                            )
                        : null,
                    onRefresh: !auth.backendEnabled
                        ? null
                        : () => ref.read(authProvider.notifier).refreshData(),
                  );
                },
              );
            },
            routes: [
              GoRoute(
                path: 'edit',
                name: 'edit-group',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return _GroupScopeConsumer(
                    builder: (context, ref) {
                      final group =
                          ref.watch(groupProvider).findGroupById(groupId);
                      return EditGroupScreen(
                        groupId: groupId,
                        initialGroup: group,
                        onGroupUpdated: (updatedGroup) {
                          ref
                              .read(groupProvider.notifier)
                              .updateGroup(updatedGroup);
                        },
                      );
                    },
                  );
                },
              ),
              GoRoute(
                path: 'activity',
                name: 'group-activity',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return _GroupScopeConsumer(
                    builder: (context, ref) {
                      final groupState = ref.watch(groupProvider);
                      final group = groupState.findGroupById(groupId);
                      return GroupActivityLogScreen(
                        groupId: groupId,
                        groupName: group?.name,
                        activities: groupState.activityForGroup(groupId),
                      );
                    },
                  );
                },
              ),
              GoRoute(
                path: 'expenses',
                name: 'expenses',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return _GroupScopeConsumer(
                    builder: (context, ref) {
                      final groupExpenses = ref
                          .watch(expenseProvider)
                          .where((e) => e.groupId == groupId)
                          .toList();
                      return ExpenseListScreen(
                        groupId: groupId,
                        expenses: groupExpenses,
                        onAddExpense: () =>
                            context.go('/groups/$groupId/expenses/add'),
                        onExpenseTap: (expense) => context.go(
                          '/groups/$groupId/expenses/${expense.id}',
                        ),
                      );
                    },
                  );
                },
                routes: [
                  GoRoute(
                    path: 'add',
                    name: 'add-expense',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      return _GroupScopeConsumer(
                        builder: (context, ref) => AddExpenseScreen(
                          groupId: groupId,
                          roommates: _groupRoommates(ref, groupId),
                          onExpenseAdded: (newExpense) {
                            unawaited(
                              ref
                                  .read(expenseProvider.notifier)
                                  .addExpense(newExpense),
                            );
                            ref.read(groupProvider.notifier).logActivity(
                                  groupId: groupId,
                                  type: 'expense',
                                  message:
                                      'Expense added: ${newExpense.title} (${formatUzs(newExpense.amountUzs)})',
                                );
                          },
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'search',
                    name: 'expense-search',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      return _GroupScopeConsumer(
                        builder: (context, ref) {
                          final groupExpenses = ref
                              .watch(expenseProvider)
                              .where((e) => e.groupId == groupId)
                              .toList();
                          return ExpenseSearchScreen(
                            groupId: groupId,
                            expenses: groupExpenses,
                            onExpenseTap: (expense) => context.go(
                              '/groups/$groupId/expenses/${expense.id}',
                            ),
                          );
                        },
                      );
                    },
                  ),
                  GoRoute(
                    path: ':expenseId',
                    name: 'expense-detail',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      final expenseId = state.pathParameters['expenseId']!;
                      return _GroupScopeConsumer(
                        builder: (context, ref) {
                          final expenses = ref.watch(expenseProvider);
                          final expense = _findExpense(expenses, expenseId);
                          return ExpenseDetailScreen(
                            groupId: groupId,
                            expenseId: expenseId,
                            expense: expense,
                            roommates: _groupRoommates(ref, groupId),
                            onEditTap: () => context.go(
                              '/groups/$groupId/expenses/$expenseId/edit',
                            ),
                            onDeleteExpense: (id) {
                              final deletedTitle = expense?.title ?? id;
                              unawaited(
                                ref
                                    .read(expenseProvider.notifier)
                                    .deleteExpense(id),
                              );
                              ref.read(groupProvider.notifier).logActivity(
                                    groupId: groupId,
                                    type: 'expense',
                                    message: 'Expense deleted: $deletedTitle',
                                  );
                            },
                          );
                        },
                      );
                    },
                    routes: [
                      GoRoute(
                        path: 'edit',
                        name: 'edit-expense',
                        builder: (context, state) {
                          final groupId = state.pathParameters['groupId']!;
                          final expenseId = state.pathParameters['expenseId']!;
                          return _GroupScopeConsumer(
                            builder: (context, ref) {
                              final expense = _findExpense(
                                ref.watch(expenseProvider),
                                expenseId,
                              );
                              return EditExpenseScreen(
                                groupId: groupId,
                                expenseId: expenseId,
                                initialExpense: expense,
                                roommates: _groupRoommates(ref, groupId),
                                onExpenseUpdated: (updatedExpense) {
                                  unawaited(
                                    ref
                                        .read(expenseProvider.notifier)
                                        .updateExpense(updatedExpense),
                                  );
                                  ref.read(groupProvider.notifier).logActivity(
                                        groupId: groupId,
                                        type: 'expense',
                                        message:
                                            'Expense updated: ${updatedExpense.title} (${formatUzs(updatedExpense.amountUzs)})',
                                      );
                                },
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
              GoRoute(
                path: 'categories',
                name: 'expense-categories',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return _GroupScopeConsumer(
                    builder: (context, ref) {
                      final groupExpenses = ref
                          .watch(expenseProvider)
                          .where((e) => e.groupId == groupId)
                          .toList();
                      return ExpenseCategoryScreen(
                        groupId: groupId,
                        expenses: groupExpenses,
                        onExpenseTap: (expense) => context.go(
                          '/groups/$groupId/expenses/${expense.id}',
                        ),
                      );
                    },
                  );
                },
              ),
              GoRoute(
                path: 'budget',
                name: 'monthly-budget',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return _GroupScopeConsumer(
                    builder: (context, ref) {
                      final group =
                          ref.watch(groupProvider).findGroupById(groupId);
                      final groupExpenses = ref
                          .watch(expenseProvider)
                          .where((e) => e.groupId == groupId)
                          .toList();
                      return MonthlyBudgetScreen(
                        groupId: groupId,
                        group: group,
                        expenses: groupExpenses,
                      );
                    },
                  );
                },
              ),
              GoRoute(
                path: 'balances',
                name: 'balances',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return _ledgerView(
                    (context, ref) => BalancesOverviewScreen(
                      groupId: groupId,
                      balances: _groupBalances(
                        ref,
                        groupId,
                        ref.watch(balanceProvider),
                      ),
                      onMemberTap: (memberId) =>
                          context.go('/groups/$groupId/balances/$memberId'),
                    ),
                  );
                },
                routes: [
                  GoRoute(
                    path: ':memberId',
                    name: 'member-balance-ledger',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      final memberId = state.pathParameters['memberId']!;
                      return _ledgerView((context, ref) {
                        final repayments = ref.watch(balanceProvider);
                        final summaries = _groupBalances(ref, groupId, repayments)
                            .where((b) => b.memberId == memberId);
                        return MemberBalanceLedgerScreen(
                          groupId: groupId,
                          memberId: memberId,
                          summary: summaries.isEmpty ? null : summaries.first,
                          debts: _groupDebts(ref, groupId, repayments),
                          memberNames: _memberNames(ref, groupId),
                        );
                      });
                    },
                  ),
                ],
              ),
              GoRoute(
                path: 'settle-up',
                name: 'settle-up',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return _ledgerView((context, ref) {
                    final allDebts =
                        _groupDebts(ref, groupId, ref.watch(balanceProvider));
                    final myId = _currentMemberId(ref, groupId);
                    final visibleDebts = myId == null
                        ? allDebts
                        : allDebts
                            .where((d) => d.fromMemberId == myId)
                            .toList();
                    return SettleUpListScreen(
                      groupId: groupId,
                      debts: visibleDebts,
                      memberNames: _memberNames(ref, groupId),
                      onRecordRepayment: () =>
                          context.push('/groups/$groupId/settle-up/record'),
                      onDebtTap: (debt) => context.push(
                        Uri(
                          path: '/groups/$groupId/settle-up/record',
                          queryParameters: {
                            'from': debt.fromMemberId,
                            'to': debt.toMemberId,
                            'amount': '${debt.amountUzs}',
                          },
                        ).toString(),
                      ),
                      onOpenHistory: () =>
                          context.push('/groups/$groupId/repayments'),
                      onExport: () =>
                          context.push('/groups/$groupId/settle-up/export'),
                    );
                  });
                },
                routes: [
                  GoRoute(
                    path: 'record',
                    name: 'record-repayment',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      final query = state.uri.queryParameters;
                      return _ledgerView((context, ref) {
                        final myId = _currentMemberId(ref, groupId);
                        final allDebts = _groupDebts(
                          ref,
                          groupId,
                          ref.watch(balanceProvider),
                        );
                        final visibleDebts = myId == null
                            ? allDebts
                            : allDebts
                                .where((d) => d.fromMemberId == myId)
                                .toList();
                        return RecordRepaymentScreen(
                          groupId: groupId,
                          roommates: _groupRoommates(ref, groupId),
                          debts: visibleDebts,
                          initialFromId: myId ?? query['from'],
                          initialToId: query['to'],
                          lockedFromId: myId,
                          initialAmountUzs: int.tryParse(query['amount'] ?? ''),
                          onRepaymentRecorded: (repayment) {
                            final saveFuture = ref
                                .read(balanceProvider.notifier)
                                .addRepayment(
                                  repayment,
                                  expenses: ref.read(expenseProvider),
                                );
                            unawaited(saveFuture);
                            final fromName = _memberNameById(
                              ref,
                              groupId,
                              repayment.fromMemberId,
                            );
                            final toName = _memberNameById(
                              ref,
                              groupId,
                              repayment.toMemberId,
                            );
                            ref.read(groupProvider.notifier).logActivity(
                                  groupId: groupId,
                                  type: 'repayment',
                                  message:
                                      'Repayment recorded: $fromName paid $toName (${formatUzs(repayment.amountUzs)})',
                                );
                          },
                        );
                      });
                    },
                  ),
                  GoRoute(
                    path: 'export',
                    name: 'export-settlement',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      return _ledgerView((context, ref) {
                        final repayments = ref.watch(balanceProvider);
                        final group = ref
                            .watch(groupProvider)
                            .findGroupById(groupId);
                        return ExportSettlementScreen(
                          groupId: groupId,
                          groupName: group?.name ?? 'Apartment group',
                          balances: _groupBalances(ref, groupId, repayments),
                          debts: _groupDebts(ref, groupId, repayments),
                          memberNames: _memberNames(ref, groupId),
                        );
                      });
                    },
                  ),
                ],
              ),
              GoRoute(
                path: 'repayments',
                name: 'repayments',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return _ledgerView((context, ref) {
                    final all = ref.watch(balanceProvider);
                    final myId = _currentMemberId(ref, groupId);
                    final visible = myId == null
                        ? all
                        : all
                            .where(
                              (r) =>
                                  r.fromMemberId == myId ||
                                  r.toMemberId == myId,
                            )
                            .toList();
                    return RepaymentHistoryScreen(
                      groupId: groupId,
                      repayments: visible,
                      memberNames: _memberNames(ref, groupId),
                      onRepaymentTap: (repayment) => context.push(
                        '/groups/$groupId/repayments/${repayment.id}',
                      ),
                    );
                  });
                },
                routes: [
                  GoRoute(
                    path: ':repaymentId',
                    name: 'repayment-detail',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      final repaymentId = state.pathParameters['repaymentId']!;
                      return _ledgerView((context, ref) {
                        final repayment = findRepayment(
                          ref.watch(balanceProvider),
                          repaymentId,
                        );
                        final myId = _currentMemberId(ref, groupId);
                        final canDelete = myId == null ||
                            repayment?.fromMemberId == myId;
                        return RepaymentDetailScreen(
                          groupId: groupId,
                          repaymentId: repaymentId,
                          repayment: repayment,
                          memberNames: _memberNames(ref, groupId),
                          onDeleteRepayment: canDelete
                              ? (id) {
                                  final fromName = repayment != null
                                      ? _memberNameById(
                                          ref,
                                          groupId,
                                          repayment.fromMemberId,
                                        )
                                      : '';
                                  final toName = repayment != null
                                      ? _memberNameById(
                                          ref,
                                          groupId,
                                          repayment.toMemberId,
                                        )
                                      : '';
                                  final amount = repayment?.amountUzs;
                                  ref
                                      .read(balanceProvider.notifier)
                                      .removeRepayment(id);
                                  ref.read(groupProvider.notifier).logActivity(
                                        groupId: groupId,
                                        type: 'repayment',
                                        message: amount != null
                                            ? 'Repayment reverted: $fromName to $toName (${formatUzs(amount)})'
                                            : 'Repayment reverted: $id',
                                      );
                                }
                              : null,
                        );
                      });
                    },
                  ),
                ],
              ),
              GoRoute(
                path: 'members',
                name: 'members',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return _GroupScopeConsumer(
                    builder: (context, ref) {
                      final auth = ref.watch(authProvider);
                      final isOwner = _isCurrentUserGroupOwner(ref, groupId);
                      return MembersListScreen(
                        groupId: groupId,
                        roommates: _groupRoommates(ref, groupId),
                        onAddMember: () {
                          if (!auth.backendEnabled) {
                            context.go('/groups/$groupId/members/add');
                            return;
                          }
                          if (!isOwner) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Only the group owner can add members',
                                ),
                              ),
                            );
                            return;
                          }
                          unawaited(
                            showAddMemberByUsernameDialog(
                              context,
                              ref,
                              groupId: groupId,
                            ),
                          );
                        },
                        onRoommateTap: (roommate) => context
                            .go('/groups/$groupId/members/${roommate.id}'),
                      );
                    },
                  );
                },
                routes: [
                  GoRoute(
                    path: 'add',
                    name: 'add-member',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      return _GroupScopeConsumer(
                        builder: (context, ref) => AddMemberScreen(
                          groupId: groupId,
                          existingNames: [
                            for (final r in _groupRoommates(ref, groupId))
                              r.name,
                          ],
                          onMemberAdded: (newRoommate) {
                            ref
                                .read(memberProvider.notifier)
                                .addMember(newRoommate);
                            _syncMemberCount(ref, groupId);
                          },
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: ':memberId',
                    name: 'member-profile',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      final memberId = state.pathParameters['memberId']!;
                      return _GroupScopeConsumer(
                        builder: (context, ref) {
                          // Signed in, only the owner can remove others and
                          // anyone can remove themselves (same as the server).
                          final canRemove =
                              _isCurrentUserGroupOwner(ref, groupId) ||
                                  memberId == _currentMemberId(ref, groupId);
                          final openDebtCount = _groupDebts(
                            ref,
                            groupId,
                            ref.watch(balanceProvider),
                          )
                              .where(
                                (d) =>
                                    d.fromMemberId == memberId ||
                                    d.toMemberId == memberId,
                              )
                              .length;
                          return MemberProfileScreen(
                            groupId: groupId,
                            memberId: memberId,
                            roommate: findRoommate(
                              ref.watch(memberProvider),
                              memberId,
                            ),
                            openDebtCount: openDebtCount,
                            onRemoveMember: !canRemove
                                ? null
                                : (id) {
                                    ref
                                        .read(memberProvider.notifier)
                                        .removeMember(id);
                                    _syncMemberCount(ref, groupId);
                                  },
                          );
                        },
                      );
                    },
                    routes: [
                      GoRoute(
                        path: 'edit',
                        name: 'edit-member',
                        builder: (context, state) {
                          final groupId = state.pathParameters['groupId']!;
                          final memberId = state.pathParameters['memberId']!;
                          return _GroupScopeConsumer(
                            builder: (context, ref) => EditMemberScreen(
                              groupId: groupId,
                              memberId: memberId,
                              otherNames: [
                                for (final r in _groupRoommates(ref, groupId))
                                  if (r.id != memberId) r.name,
                              ],
                              initialRoommate: findRoommate(
                                ref.watch(memberProvider),
                                memberId,
                              ),
                              onMemberUpdated: (updated) => ref
                                  .read(memberProvider.notifier)
                                  .updateMember(updated),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
              GoRoute(
                path: 'templates',
                name: 'expense-templates',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return _GroupScopeConsumer(
                    builder: (context, ref) {
                      final groupRoommates = _groupRoommates(ref, groupId);
                      return ExpenseTemplatesApiScreen(
                        groupId: groupId,
                        templates: ref.watch(expenseTemplatesProvider),
                        roommates: groupRoommates,
                        onRetry: () =>
                            ref.invalidate(expenseTemplatesProvider),
                        onQuickAdd: (template, payerId) {
                          final newExpense = expenseFromTemplate(
                            template: template,
                            groupId: groupId,
                            payerId: payerId,
                            roommateIds: [
                              for (final r in groupRoommates) r.id,
                            ],
                          );
                          unawaited(
                            ref
                                .read(expenseProvider.notifier)
                                .addExpense(newExpense),
                          );
                          ref.read(groupProvider.notifier).logActivity(
                                groupId: groupId,
                                type: 'expense',
                                message:
                                    'Expense added: ${newExpense.title} (${formatUzs(newExpense.amountUzs)})',
                              );
                        },
                      );
                    },
                  );
                },
              ),
              GoRoute(
                path: 'ai',
                name: 'ai-hub',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return AiAssistantHubScreen(groupId: groupId);
                },
                routes: [
                  GoRoute(
                    path: 'parser',
                    name: 'ai-parser',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      return AiTelegramParserScreen(groupId: groupId);
                    },
                  ),
                  GoRoute(
                    path: 'advisor',
                    name: 'ai-advisor',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      return _GroupScopeConsumer(
                        builder: (context, ref) {
                          final group =
                              ref.watch(groupProvider).findGroupById(groupId);
                          final expenses = ref.watch(expenseProvider);
                          return AiBudgetAdvisorScreen(
                            groupId: groupId,
                            input: AdvisorInput(
                              groupName: group?.name ?? 'Our flat',
                              monthlyBudgetUzs: group?.monthlyBudgetUzs ?? 0,
                              roommateCount: group?.memberCount ?? 1,
                              expenses: [
                                for (final expense in expenses)
                                  if (expense.groupId == groupId)
                                    AdvisorExpense(
                                      title: expense.title,
                                      amountUzs: expense.amountUzs,
                                      category: expense.category.name,
                                    ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                  GoRoute(
                    path: 'saved',
                    name: 'ai-saved-insights',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      return AiSavedInsightsScreen(groupId: groupId);
                    },
                  ),
                ],
              ),
              GoRoute(
                path: 'checklist',
                name: 'shopping-checklist',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return ShoppingChecklistScreen(groupId: groupId);
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/currency-rates',
        name: 'currency-rates',
        builder: (context, state) => _GroupScopeConsumer(
          builder: (context, ref) => CurrencyRatesApiScreen(
            rates: ref.watch(currencyRatesProvider),
            onRetry: () => ref.invalidate(currencyRatesProvider),
            onOpenConverter: () => context.push('/currency-converter'),
          ),
        ),
      ),
      GoRoute(
        path: '/currency-converter',
        name: 'currency-converter',
        builder: (context, state) => _GroupScopeConsumer(
          builder: (context, ref) => CurrencyConverterScreen(
            rates: ref.watch(currencyRatesProvider),
            onRetry: () => ref.invalidate(currencyRatesProvider),
          ),
        ),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const AppSettingsScreen(),
      ),
      GoRoute(
        path: AboutAndGuideScreen.routePath,
        name: 'about',
        builder: (context, state) => const AboutAndGuideScreen(),
      ),
    ],
  );
}

final ProviderContainer _fallbackRouterContainer = ProviderContainer();

class _GroupScopeConsumer extends StatelessWidget {
  final Widget Function(BuildContext context, WidgetRef ref) builder;

  const _GroupScopeConsumer({required this.builder});

  @override
  Widget build(BuildContext context) {
    final hasScope =
        context.findAncestorWidgetOfExactType<ProviderScope>() != null ||
            context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
                null;
    final consumer = Consumer(
      builder: (context, ref, _) => builder(context, ref),
    );
    if (hasScope) {
      return consumer;
    }
    return UncontrolledProviderScope(
      container: _fallbackRouterContainer,
      child: consumer,
    );
  }
}