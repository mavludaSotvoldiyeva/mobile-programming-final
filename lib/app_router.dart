import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'models/expense.dart';
import 'models/repayment.dart';
import 'models/roommate.dart';
import 'state/balance_provider.dart';
import 'state/group_provider.dart';
import 'state/member_api_provider.dart';
import 'ui/screens/about_and_guide_screen.dart';
import 'ui/screens/add_expense_screen.dart';
import 'ui/screens/add_member_screen.dart';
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

final ValueNotifier<List<Roommate>> _demoRoommatesNotifier =
    ValueNotifier<List<Roommate>>([
  const Roommate(
    id: 'member-1',
    groupId: 'chilonzor-flat-42',
    name: 'Komil',
    telegramUsername: 'komil_q',
    roomNote: 'Room A',
  ),
  const Roommate(
    id: 'member-2',
    groupId: 'chilonzor-flat-42',
    name: 'Mavluda',
    telegramUsername: 'mavluda_s',
    roomNote: 'Room B',
  ),
  const Roommate(
    id: 'member-3',
    groupId: 'chilonzor-flat-42',
    name: 'Nurlan',
    telegramUsername: 'nurlan_m',
    roomNote: 'Room C',
  ),
  const Roommate(
    id: 'member-4',
    groupId: 'chilonzor-flat-42',
    name: 'Dilnavoz',
    telegramUsername: 'dilnavoz_s',
    roomNote: 'Room D',
  ),
]);

/// Current roommates list (kept as a getter so existing screens still work).
List<Roommate> get _demoRoommates => _demoRoommatesNotifier.value;

Roommate? _findRoommate(List<Roommate> roommates, String memberId) {
  for (final roommate in roommates) {
    if (roommate.id == memberId) return roommate;
  }
  return null;
}

final ValueNotifier<List<Expense>> _demoExpensesNotifier =
    ValueNotifier<List<Expense>>([
  Expense(
    id: 'exp-1',
    groupId: 'chilonzor-flat-42',
    title: 'Weekly Bazaar Groceries',
    amountUzs: 200000,
    category: ExpenseCategory.groceries,
    paidBy: 'member-1',
    sharedWith: const ['member-1', 'member-2', 'member-3', 'member-4'],
    createdAt: DateTime(2026, 11, 20),
  ),
  Expense(
    id: 'exp-2',
    groupId: 'chilonzor-flat-42',
    title: 'Uztelecom Fiber Internet',
    amountUzs: 120000,
    category: ExpenseCategory.internet,
    paidBy: 'member-2',
    sharedWith: const ['member-1', 'member-2', 'member-3', 'member-4'],
    createdAt: DateTime(2026, 11, 18),
  ),
]);

// Repayments live in balanceProvider (Riverpod). Expenses and roommates are
// still in the demo notifiers above, so balance screens listen to both.
final Listenable _ledgerListenable = Listenable.merge([
  _demoExpensesNotifier,
  _demoRoommatesNotifier,
]);

Widget _ledgerView(Widget Function(BuildContext context, WidgetRef ref) build) {
  return ListenableBuilder(
    listenable: _ledgerListenable,
    builder: (context, _) =>
        Consumer(builder: (context, ref, _) => build(context, ref)),
  );
}

List<Roommate> _groupRoommates(String groupId) =>
    _demoRoommates.where((r) => r.groupId == groupId).toList();

Map<String, String> _memberNames(String groupId) => {
  for (final roommate in _groupRoommates(groupId)) roommate.id: roommate.name,
};

List<PairwiseDebt> _groupDebts(String groupId, List<Repayment> repayments) =>
    calculatePairwiseDebts(
      groupId: groupId,
      expenses: _demoExpensesNotifier.value,
      repayments: repayments,
    );

List<BalanceSummary> _groupBalances(
  String groupId,
  List<Repayment> repayments,
) => calculateBalances(
  groupId: groupId,
  roommates: _demoRoommates,
  expenses: _demoExpensesNotifier.value,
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
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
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
            return MyGroupsListScreen(
              groups: groupState.filteredActiveGroups,
              totalActiveCount: groupState.activeGroups.length,
              searchQuery: groupState.searchQuery,
              onSearchChanged: (query) =>
                  ref.read(groupProvider.notifier).setSearchQuery(query),
              onCreateGroup: () => context.go('/groups/create'),
              onGroupTap: (group) => context.go('/groups/${group.id}'),
              onOpenArchived: () => context.go('/groups/archived'),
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
                  ref.read(groupProvider.notifier).addGroup(newGroup);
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
                  return ValueListenableBuilder<List<Expense>>(
                    valueListenable: _demoExpensesNotifier,
                    builder: (context, expenses, _) {
                      final groupExpenses =
                          expenses.where((e) => e.groupId == groupId).toList();
                      return GroupDashboardScreen(
                        groupId: groupId,
                        group: group,
                        userNetBalanceUzs:
                            groupId == 'chilonzor-flat-42' ? 120000 : 0,
                        recentExpenses: groupExpenses,
                      );
                    },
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
                  return ValueListenableBuilder<List<Expense>>(
                    valueListenable: _demoExpensesNotifier,
                    builder: (context, expenses, _) {
                      final groupExpenses =
                          expenses.where((e) => e.groupId == groupId).toList();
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
                      final groupRoommates = _demoRoommates
                          .where((r) => r.groupId == groupId)
                          .toList();
                      return AddExpenseScreen(
                        groupId: groupId,
                        roommates: groupRoommates,
                        onExpenseAdded: (newExpense) {
                          _demoExpensesNotifier.value = [
                            newExpense,
                            ..._demoExpensesNotifier.value,
                          ];
                        },
                      );
                    },
                  ),
GoRoute(
                    path: 'search',
                    name: 'expense-search',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      return ValueListenableBuilder<List<Expense>>(
                        valueListenable: _demoExpensesNotifier,
                        builder: (context, expenses, _) {
                          final groupExpenses = expenses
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
                      final groupRoommates = _demoRoommates
                          .where((r) => r.groupId == groupId)
                          .toList();
                      return ValueListenableBuilder<List<Expense>>(
                        valueListenable: _demoExpensesNotifier,
                        builder: (context, expenses, _) {
                          final expense = _findExpense(expenses, expenseId);
                          return ExpenseDetailScreen(
                            groupId: groupId,
                            expenseId: expenseId,
                            expense: expense,
                            roommates: groupRoommates,
                            onEditTap: () => context.go(
                              '/groups/$groupId/expenses/$expenseId/edit',
                            ),
                            onDeleteExpense: (id) {
                              _demoExpensesNotifier.value =
                                  _demoExpensesNotifier.value
                                      .where((e) => e.id != id)
                                      .toList();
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
                          final expense = _findExpense(
                            _demoExpensesNotifier.value,
                            expenseId,
                          );
                          final groupRoommates = _demoRoommates
                              .where((r) => r.groupId == groupId)
                              .toList();
                          return EditExpenseScreen(
                            groupId: groupId,
                            expenseId: expenseId,
                            initialExpense: expense,
                            roommates: groupRoommates,
                            onExpenseUpdated: (updatedExpense) {
                              final existing = _demoExpensesNotifier.value;
                              final index = existing.indexWhere(
                                (e) => e.id == updatedExpense.id,
                              );
                              if (index != -1) {
                                final copy = [...existing];
                                copy[index] = updatedExpense;
                                _demoExpensesNotifier.value = copy;
                              }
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
                  return ValueListenableBuilder<List<Expense>>(
                    valueListenable: _demoExpensesNotifier,
                    builder: (context, expenses, _) {
                      final groupExpenses = expenses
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
                      return ValueListenableBuilder<List<Expense>>(
                        valueListenable: _demoExpensesNotifier,
                        builder: (context, expenses, _) {
                          final groupExpenses = expenses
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
                        final summaries = _groupBalances(groupId, repayments)
                            .where((b) => b.memberId == memberId);
                        return MemberBalanceLedgerScreen(
                          groupId: groupId,
                          memberId: memberId,
                          summary: summaries.isEmpty ? null : summaries.first,
                          debts: _groupDebts(groupId, repayments),
                          memberNames: _memberNames(groupId),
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
                  return _ledgerView(
                    (context, ref) => SettleUpListScreen(
                      groupId: groupId,
                      debts: _groupDebts(groupId, ref.watch(balanceProvider)),
                      memberNames: _memberNames(groupId),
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
                    ),
                  );
                },
                routes: [
                  GoRoute(
                    path: 'record',
                    name: 'record-repayment',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      final query = state.uri.queryParameters;
                      return _ledgerView(
                        (context, ref) => RecordRepaymentScreen(
                          groupId: groupId,
                          roommates: _groupRoommates(groupId),
                          debts: _groupDebts(groupId, ref.watch(balanceProvider)),
                          initialFromId: query['from'],
                          initialToId: query['to'],
                          initialAmountUzs: int.tryParse(query['amount'] ?? ''),
                          onRepaymentRecorded: (repayment) => ref
                              .read(balanceProvider.notifier)
                              .addRepayment(
                                repayment,
                                expenses: _demoExpensesNotifier.value,
                              ),
                        ),
                      );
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
                          balances: _groupBalances(groupId, repayments),
                          debts: _groupDebts(groupId, repayments),
                          memberNames: _memberNames(groupId),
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
                  return _ledgerView(
                    (context, ref) => RepaymentHistoryScreen(
                      groupId: groupId,
                      repayments: ref.watch(balanceProvider),
                      memberNames: _memberNames(groupId),
                      onRepaymentTap: (repayment) => context.push(
                        '/groups/$groupId/repayments/${repayment.id}',
                      ),
                    ),
                  );
                },
                routes: [
                  GoRoute(
                    path: ':repaymentId',
                    name: 'repayment-detail',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      final repaymentId = state.pathParameters['repaymentId']!;
                      return _ledgerView(
                        (context, ref) => RepaymentDetailScreen(
                          groupId: groupId,
                          repaymentId: repaymentId,
                          repayment: findRepayment(
                            ref.watch(balanceProvider),
                            repaymentId,
                          ),
                          memberNames: _memberNames(groupId),
                          onDeleteRepayment: (id) => ref
                              .read(balanceProvider.notifier)
                              .removeRepayment(id),
                        ),
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: 'members',
                name: 'members',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return ValueListenableBuilder<List<Roommate>>(
                    valueListenable: _demoRoommatesNotifier,
                    builder: (context, roommates, _) {
                      final groupRoommates = roommates
                          .where((r) => r.groupId == groupId)
                          .toList();
                      return MembersListScreen(
                        groupId: groupId,
                        roommates: groupRoommates,
                        onAddMember: () =>
                            context.go('/groups/$groupId/members/add'),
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
                      return AddMemberScreen(
                        groupId: groupId,
                        onMemberAdded: (newRoommate) {
                          _demoRoommatesNotifier.value = [
                            ..._demoRoommatesNotifier.value,
                            newRoommate,
                          ];
                        },
                      );
                    },
                  ),
                  GoRoute(
                    path: ':memberId',
                    name: 'member-profile',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      final memberId = state.pathParameters['memberId']!;
                      return ValueListenableBuilder<List<Roommate>>(
                        valueListenable: _demoRoommatesNotifier,
                        builder: (context, roommates, _) {
                          return MemberProfileScreen(
                            groupId: groupId,
                            memberId: memberId,
                            roommate: _findRoommate(roommates, memberId),
                            onRemoveMember: (id) {
                              _demoRoommatesNotifier.value =
                                  _demoRoommatesNotifier.value
                                      .where((r) => r.id != id)
                                      .toList();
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
                          return EditMemberScreen(
                            groupId: groupId,
                            memberId: memberId,
                            initialRoommate: _findRoommate(
                              _demoRoommatesNotifier.value,
                              memberId,
                            ),
                            onMemberUpdated: (updated) {
                              final existing = _demoRoommatesNotifier.value;
                              final index =
                                  existing.indexWhere((r) => r.id == updated.id);
                              if (index != -1) {
                                final copy = [...existing];
                                copy[index] = updated;
                                _demoRoommatesNotifier.value = copy;
                              }
                            },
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
                    builder: (context, ref) => ExpenseTemplatesApiScreen(
                      groupId: groupId,
                      templates: ref.watch(expenseTemplatesProvider),
                      roommates: _groupRoommates(groupId),
                      onRetry: () => ref.invalidate(expenseTemplatesProvider),
                      onQuickAdd: (template, payerId) {
                        final newExpense = expenseFromTemplate(
                          template: template,
                          groupId: groupId,
                          payerId: payerId,
                          roommateIds: [
                            for (final r in _groupRoommates(groupId)) r.id,
                          ],
                        );
                        _demoExpensesNotifier.value = [
                          newExpense,
                          ..._demoExpensesNotifier.value,
                        ];
                      },
                    ),
                  );
                },
              ),
              GoRoute(
                path: 'ai',
                name: 'ai-hub',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return _RoutePlaceholderScreen(
                    title: 'AI Assistant Hub',
                    routeLabel: '/groups/$groupId/ai',
                    groupId: groupId,
                  );
                },
                routes: [
                  GoRoute(
                    path: 'parser',
                    name: 'ai-parser',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      return _RoutePlaceholderScreen(
                        title: 'AI Telegram Parser',
                        routeLabel: '/groups/$groupId/ai/parser',
                        groupId: groupId,
                      );
                    },
                  ),
                  GoRoute(
                    path: 'advisor',
                    name: 'ai-advisor',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      return _RoutePlaceholderScreen(
                        title: 'AI Budget Advisor',
                        routeLabel: '/groups/$groupId/ai/advisor',
                        groupId: groupId,
                      );
                    },
                  ),
                  GoRoute(
                    path: 'saved',
                    name: 'ai-saved-insights',
                    builder: (context, state) {
                      final groupId = state.pathParameters['groupId']!;
                      return _RoutePlaceholderScreen(
                        title: 'Saved AI Insights',
                        routeLabel: '/groups/$groupId/ai/saved',
                        groupId: groupId,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: 'checklist',
                name: 'shopping-checklist',
                builder: (context, state) {
                  final groupId = state.pathParameters['groupId']!;
                  return _RoutePlaceholderScreen(
                    title: 'Shopping Checklist',
                    routeLabel: '/groups/$groupId/checklist',
                    groupId: groupId,
                  );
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
        builder: (context, state) => const _RoutePlaceholderScreen(
          title: 'App Settings',
          routeLabel: '/settings',
        ),
      ),
      GoRoute(
        path: AboutAndGuideScreen.routePath,
        name: 'about',
        builder: (context, state) => const AboutAndGuideScreen(),
      ),
    ],
  );
}

class _RoutePlaceholderScreen extends StatelessWidget {
  final String title;
  final String routeLabel;
  final String? groupId;

  const _RoutePlaceholderScreen({
    required this.title,
    required this.routeLabel,
    this.groupId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.construction_outlined,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Route: $routeLabel',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                if (groupId != null) ...[
                  const SizedBox(height: 4),
                  Text('Group ID: $groupId'),
                ],
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/groups');
                    }
                  },
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Back'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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