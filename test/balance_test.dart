import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:split_split/app_router.dart';
import 'package:split_split/data/repayment_storage_service.dart';
import 'package:split_split/models/expense.dart';
import 'package:split_split/models/repayment.dart';
import 'package:split_split/models/roommate.dart';
import 'package:split_split/state/balance_provider.dart';
import 'package:split_split/ui/screens/balances_overview_screen.dart';
import 'package:split_split/ui/screens/export_settlement_screen.dart';
import 'package:split_split/ui/screens/member_balance_ledger_screen.dart';
import 'package:split_split/ui/screens/record_repayment_screen.dart';
import 'package:split_split/ui/screens/repayment_detail_screen.dart';
import 'package:split_split/ui/screens/repayment_history_screen.dart';
import 'package:split_split/ui/screens/settle_up_list_screen.dart';
import 'package:split_split/ui/widgets/balance_badge.dart';

void main() {
  // Every test starts with empty phone storage, so saved repayments from
  // one test never leak into the next.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Repayment repayment({
    String id = 'payment-1',
    String groupId = 'flat-1',
    String from = 'b',
    String to = 'a',
    int amount = 50000,
  }) => Repayment(
    id: id,
    groupId: groupId,
    fromMemberId: from,
    toMemberId: to,
    amountUzs: amount,
    methodNote: 'Cash',
    createdAt: DateTime.utc(2026, 11, 29, 12),
  );

  group('Repayment', () {
    test('survives JSON encoding and decoding with every field intact', () {
      final original = repayment();
      final restored = Repayment.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
      );
      expect(restored.toJson(), original.toJson());
      expect(restored.createdAt.isUtc, isTrue);
    });

    test('rejects non-positive amounts, self-payments and invalid IDs', () {
      expect(() => repayment(amount: 0), throwsArgumentError);
      expect(() => repayment(amount: -1), throwsArgumentError);
      expect(() => repayment(from: 'a', to: 'a'), throwsArgumentError);
      expect(() => repayment(id: ''), throwsArgumentError);
      expect(() => repayment(groupId: ' '), throwsArgumentError);
      expect(() => repayment(from: ''), throwsArgumentError);
      expect(() => repayment(to: ' a '), throwsArgumentError);
    });

    test('rejects fractional or missing saved amounts without truncation', () {
      for (final invalid in [10.5, '50000', null]) {
        final json = repayment().toJson()..['amountUzs'] = invalid;
        expect(() => Repayment.fromJson(json), throwsFormatException);
      }
    });

    test('allows older records without an optional method note', () {
      final json = repayment().toJson()..remove('methodNote');
      expect(Repayment.fromJson(json).methodNote, isEmpty);
    });
  });

  group('BalanceSummary', () {
    test('derives credit and debt from supplied paid/share totals', () {
      // Allocation itself belongs to the later calculation engine milestone.
      final summaries = [
        for (final id in ['a', 'b', 'c', 'd'])
          BalanceSummary(
            groupId: 'flat-1',
            memberId: id,
            memberName: id,
            totalPaidUzs: id == 'a' ? 200000 : 0,
            totalShareUzs: 50000,
          ),
      ];
      expect(summaries.map((summary) => summary.netBalanceUzs), [
        150000,
        -50000,
        -50000,
        -50000,
      ]);
      expect(summaries.fold(0, (sum, row) => sum + row.netBalanceUzs), 0);
    });

    test('partial and full repayments reduce both debt and credit', () {
      for (final amount in [20000, 50000]) {
        final debtor = BalanceSummary(
          groupId: 'flat-1',
          memberId: 'b',
          memberName: 'Debtor',
          totalPaidUzs: 0,
          totalShareUzs: 50000,
          repaymentsSentUzs: amount,
        );
        final creditor = BalanceSummary(
          groupId: 'flat-1',
          memberId: 'a',
          memberName: 'Creditor',
          totalPaidUzs: 100000,
          totalShareUzs: 50000,
          repaymentsReceivedUzs: amount,
        );
        expect(debtor.netBalanceUzs, -50000 + amount);
        expect(creditor.netBalanceUzs, 50000 - amount);
        expect(debtor.netBalanceUzs + creditor.netBalanceUzs, 0);
        expect(creditor.totalPaidUzs, 100000);
      }
    });
  });

  const rows = [
    BalanceSummary(
      groupId: 'flat-1',
      memberId: 'a',
      memberName: 'Nurlan',
      totalPaidUzs: 200000,
      totalShareUzs: 50000,
    ),
    BalanceSummary(
      groupId: 'flat-1',
      memberId: 'b',
      memberName: 'Roommate B',
      totalPaidUzs: 0,
      totalShareUzs: 150000,
    ),
    BalanceSummary(
      groupId: 'flat-1',
      memberId: 'c',
      memberName: 'Roommate C',
      totalPaidUzs: 0,
      totalShareUzs: 0,
    ),
    BalanceSummary(
      groupId: 'another-flat',
      memberId: 'd',
      memberName: 'Other group member',
      totalPaidUzs: 999999,
      totalShareUzs: 0,
    ),
  ];

  testWidgets(
    'shows signed UZS and status labels only for the selected group',
    (tester) async {
      String? selectedId;
      await tester.pumpWidget(
        MaterialApp(
          home: BalancesOverviewScreen(
            groupId: 'flat-1',
            balances: rows,
            onMemberTap: (id) => selectedId = id,
          ),
        ),
      );
      expect(find.text('+150,000 UZS'), findsOneWidget);
      expect(find.text('-150,000 UZS'), findsOneWidget);
      expect(find.text('0 UZS'), findsOneWidget);
      expect(find.text('To receive'), findsOneWidget);
      expect(find.text('To pay'), findsOneWidget);
      expect(find.text('Settled'), findsOneWidget);
      expect(find.text('Other group member'), findsNothing);
      await tester.tap(find.text('Nurlan'));
      expect(selectedId, 'a');
    },
  );

  testWidgets('shows empty state when there are no balances for this group', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: BalancesOverviewScreen(groupId: 'empty-flat', balances: rows),
      ),
    );
    expect(find.textContaining('No roommate balances yet.'), findsOneWidget);
    expect(find.text('Settled'), findsNothing);
  });

  testWidgets('rebuilds with new summaries when the parent updates', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: BalancesOverviewScreen(groupId: 'flat-1', balances: rows),
      ),
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: BalancesOverviewScreen(
          groupId: 'flat-1',
          balances: [
            BalanceSummary(
              groupId: 'flat-1',
              memberId: 'a',
              memberName: 'Nurlan',
              totalPaidUzs: 200000,
              totalShareUzs: 50000,
              repaymentsReceivedUzs: 150000,
            ),
          ],
        ),
      ),
    );
    expect(find.text('+150,000 UZS'), findsNothing);
    expect(find.text('0 UZS'), findsOneWidget);
    expect(find.text('Settled'), findsOneWidget);
  });

  testWidgets('supports narrow screens, long names and large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(2)),
          child: child!,
        ),
        home: const BalancesOverviewScreen(
          groupId: 'flat-1',
          balances: [
            BalanceSummary(
              groupId: 'flat-1',
              memberId: 'a',
              memberName: 'A roommate with a very long display name',
              totalPaidUzs: 200000,
              totalShareUzs: 50000,
            ),
          ],
        ),
      ),
    );
    await tester.scrollUntilVisible(find.text('+150,000 UZS'), 150);
    expect(find.text('+150,000 UZS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('Balance calculation', () {
    Expense groceries({int amount = 200000}) => Expense(
      id: 'exp-1',
      groupId: 'flat-1',
      title: 'Groceries',
      amountUzs: amount,
      category: ExpenseCategory.groceries,
      paidBy: 'a',
      sharedWith: const ['d', 'c', 'b', 'a'],
      createdAt: DateTime.utc(2026, 12, 1),
    );

    test('equal split gives leftover soums by member ID and keeps total', () {
      final shares = allocateEqualShares(100003, ['d', 'c', 'b', 'a']);
      expect(shares, {'a': 25001, 'b': 25001, 'c': 25001, 'd': 25000});
      expect(shares.values.fold(0, (sum, v) => sum + v), 100003);
      expect(allocateEqualShares(500, []), isEmpty);
    });

    test('200,000 UZS for 4 gives +150,000 to payer and -50,000 to others', () {
      final roommates = [
        for (final id in ['a', 'b', 'c', 'd'])
          Roommate(id: id, groupId: 'flat-1', name: id),
      ];
      final balances = calculateBalances(
        groupId: 'flat-1',
        roommates: roommates,
        expenses: [groceries()],
        repayments: const [],
      );
      expect(balances.map((b) => b.netBalanceUzs), [
        150000,
        -50000,
        -50000,
        -50000,
      ]);

      final debts = calculatePairwiseDebts(
        groupId: 'flat-1',
        expenses: [groceries()],
        repayments: const [],
      );
      expect(debts.length, 3);
      expect(debts.every((d) => d.toMemberId == 'a'), isTrue);
      expect(debtBetween(debts, 'b', 'a'), 50000);
      expect(debtBetween(debts, 'a', 'b'), 0);
    });

    test('a 50,000 UZS repayment reduces that pairwise debt to 0', () {
      final debts = calculatePairwiseDebts(
        groupId: 'flat-1',
        expenses: [groceries()],
        repayments: [repayment(groupId: 'flat-1', from: 'b', to: 'a')],
      );
      expect(debtBetween(debts, 'b', 'a'), 0);
      expect(debts.length, 2);
    });

    test('opposite debts between two roommates cancel out', () {
      final debts = calculatePairwiseDebts(
        groupId: 'flat-1',
        expenses: [
          groceries(amount: 100000).copyWith(sharedWith: ['a', 'b']),
          groceries(amount: 60000)
              .copyWith(id: 'exp-2', paidBy: 'b', sharedWith: ['a', 'b']),
        ],
        repayments: const [],
      );
      expect(debts.length, 1);
      expect(debts.single.fromMemberId, 'b');
      expect(debts.single.amountUzs, 20000);
    });
  });

  const flatmates = [
    Roommate(id: 'a', groupId: 'flat-1', name: 'Nurlan'),
    Roommate(id: 'b', groupId: 'flat-1', name: 'Komil'),
  ];
  const debtBA = PairwiseDebt(
    groupId: 'flat-1',
    fromMemberId: 'b',
    toMemberId: 'a',
    amountUzs: 50000,
  );

  testWidgets('settle up list names debts and shows an empty state', (
    tester,
  ) async {
    PairwiseDebt? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: SettleUpListScreen(
          groupId: 'flat-1',
          debts: const [debtBA],
          memberNames: const {'a': 'Nurlan', 'b': 'Komil'},
          onDebtTap: (debt) => tapped = debt,
        ),
      ),
    );
    expect(find.text('Komil owes Nurlan'), findsOneWidget);
    expect(find.text('50,000 UZS'), findsOneWidget);
    await tester.tap(find.text('Komil owes Nurlan'));
    expect(tapped, debtBA);

    await tester.pumpWidget(
      const MaterialApp(home: SettleUpListScreen(groupId: 'flat-1')),
    );
    expect(find.textContaining('Everyone is settled up.'), findsOneWidget);
  });

  testWidgets('record repayment form rejects invalid input and saves', (
    tester,
  ) async {
    Repayment? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: RecordRepaymentScreen(
          groupId: 'flat-1',
          roommates: flatmates,
          debts: const [debtBA],
          onRepaymentRecorded: (repayment) => saved = repayment,
        ),
      ),
    );
    await tester.tap(find.text('Save Repayment'));
    await tester.pump();
    expect(find.text('Select who paid'), findsOneWidget);
    expect(find.text('Amount is required'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: RecordRepaymentScreen(
          // A new key gives a fresh form so the route arguments pre-fill it.
          key: const ValueKey('prefilled'),
          groupId: 'flat-1',
          roommates: flatmates,
          debts: const [debtBA],
          initialFromId: 'b',
          initialToId: 'a',
          initialAmountUzs: 60000,
          onRepaymentRecorded: (repayment) => saved = repayment,
        ),
      ),
    );
    await tester.tap(find.text('Save Repayment'));
    await tester.pump();
    expect(find.text('Komil owes Nurlan only 50,000 UZS'), findsOneWidget);
    expect(saved, isNull);

    await tester.enterText(find.byType(TextFormField), '50,000');
    await tester.tap(find.text('Save Repayment'));
    await tester.pump();
    expect(saved?.amountUzs, 50000);
    expect(saved?.fromMemberId, 'b');
    expect(saved?.toMemberId, 'a');
    expect(saved?.methodNote, 'Cash');
  });

  testWidgets('repayment history lists newest first or shows empty state', (
    tester,
  ) async {
    final older = repayment(id: 'old', groupId: 'flat-1', amount: 10000);
    final newer = Repayment(
      id: 'new',
      groupId: 'flat-1',
      fromMemberId: 'b',
      toMemberId: 'a',
      amountUzs: 20000,
      methodNote: 'Payme',
      createdAt: DateTime.utc(2026, 12, 2, 9, 5),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: RepaymentHistoryScreen(
          groupId: 'flat-1',
          repayments: [older, newer],
          memberNames: const {'a': 'Nurlan', 'b': 'Komil'},
        ),
      ),
    );
    final newerY = tester.getTopLeft(find.text('20,000 UZS')).dy;
    final olderY = tester.getTopLeft(find.text('10,000 UZS')).dy;
    expect(newerY, lessThan(olderY));
    expect(find.text('2026-12-02 09:05 • Payme'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(home: RepaymentHistoryScreen(groupId: 'flat-1')),
    );
    expect(find.textContaining('No repayments recorded yet.'), findsOneWidget);
  });

  testWidgets('settle up route records a repayment and updates debts', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: createAppRouter(
            initialLocation: '/groups/chilonzor-flat-42/settle-up',
          ),
        ),
      ),
    );
    // Demo data: Komil paid 200,000 UZS groceries split by 4 roommates.
    expect(find.text('Nurlan owes Komil'), findsOneWidget);

    await tester.tap(find.text('Nurlan owes Komil'));
    await tester.pumpAndSettle();
    expect(find.text('Record Repayment'), findsOneWidget);

    await tester.tap(find.text('Save Repayment'));
    await tester.pumpAndSettle();
    expect(find.text('Settle Up'), findsOneWidget);
    expect(find.text('Nurlan owes Komil'), findsNothing);

    await tester.tap(find.byTooltip('Repayment history'));
    await tester.pumpAndSettle();
    expect(find.text('Nurlan paid Komil'), findsOneWidget);

    // Deleting the repayment from its detail screen brings the debt back.
    await tester.tap(find.text('Nurlan paid Komil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete and revert'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No repayments recorded yet.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Nurlan owes Komil'), findsOneWidget);

    await tester.tap(find.byTooltip('Export for Telegram'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('- Nurlan pays Komil 50,000 UZS'),
      findsOneWidget,
    );
  });

  testWidgets('balance ledger route shows a roommate breakdown', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: createAppRouter(
            initialLocation: '/groups/chilonzor-flat-42/balances/member-1',
          ),
        ),
      ),
    );
    // Komil paid 200,000; his share of both demo expenses is 80,000.
    expect(find.text('Komil'), findsOneWidget);
    expect(find.text('+120,000 UZS'), findsWidgets);
    expect(find.text('-80,000 UZS'), findsOneWidget);
  });

  group('BalanceNotifier', () {
    final expenses = [
      Expense(
        id: 'exp-1',
        groupId: 'flat-1',
        title: 'Groceries',
        amountUzs: 200000,
        category: ExpenseCategory.groceries,
        paidBy: 'a',
        sharedWith: const ['a', 'b', 'c', 'd'],
        createdAt: DateTime.utc(2026, 12, 1),
      ),
    ];

    test('records valid repayments and deletes them again', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(balanceProvider.notifier);

      notifier.addRepayment(
        repayment(groupId: 'flat-1', from: 'b', to: 'a'),
        expenses: expenses,
      );
      expect(container.read(balanceProvider).length, 1);
      final debts = calculatePairwiseDebts(
        groupId: 'flat-1',
        expenses: expenses,
        repayments: container.read(balanceProvider),
      );
      expect(debtBetween(debts, 'b', 'a'), 0);

      notifier.removeRepayment('payment-1');
      expect(container.read(balanceProvider), isEmpty);
    });

    test('rejects overpayments, unowed payments and duplicate IDs', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(balanceProvider.notifier);

      expect(
        () => notifier.addRepayment(
          repayment(groupId: 'flat-1', from: 'b', to: 'a', amount: 50001),
          expenses: expenses,
        ),
        throwsArgumentError,
      );
      expect(
        () => notifier.addRepayment(
          repayment(groupId: 'flat-1', from: 'a', to: 'b'),
          expenses: expenses,
        ),
        throwsArgumentError,
      );
      notifier.addRepayment(
        repayment(groupId: 'flat-1', from: 'b', to: 'a', amount: 20000),
        expenses: expenses,
      );
      expect(
        () => notifier.addRepayment(
          repayment(groupId: 'flat-1', from: 'c', to: 'a', amount: 1000),
          expenses: expenses,
        ),
        throwsArgumentError,
        reason: 'payment-1 is already used',
      );
      expect(container.read(balanceProvider).length, 1);
    });
  });

  testWidgets('repayment detail shows the receipt and confirms deletion', (
    tester,
  ) async {
    String? deletedId;
    final record = repayment(groupId: 'flat-1');
    await tester.pumpWidget(
      MaterialApp(
        home: RepaymentDetailScreen(
          groupId: 'flat-1',
          repaymentId: record.id,
          repayment: record,
          memberNames: const {'a': 'Nurlan', 'b': 'Komil'},
          onDeleteRepayment: (id) => deletedId = id,
        ),
      ),
    );
    expect(find.text('50,000 UZS'), findsOneWidget);
    expect(find.text('Komil'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);

    await tester.tap(find.text('Delete and revert'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(deletedId, isNull);

    await tester.tap(find.text('Delete and revert'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(deletedId, 'payment-1');

    await tester.pumpWidget(
      const MaterialApp(
        home: RepaymentDetailScreen(groupId: 'flat-1', repaymentId: 'gone'),
      ),
    );
    expect(find.textContaining('Repayment not found.'), findsOneWidget);
  });

  testWidgets('member ledger explains the net balance and lists debts', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MemberBalanceLedgerScreen(
          groupId: 'flat-1',
          memberId: 'b',
          summary: BalanceSummary(
            groupId: 'flat-1',
            memberId: 'b',
            memberName: 'Komil',
            totalPaidUzs: 0,
            totalShareUzs: 50000,
            repaymentsSentUzs: 20000,
          ),
          debts: [
            PairwiseDebt(
              groupId: 'flat-1',
              fromMemberId: 'b',
              toMemberId: 'a',
              amountUzs: 30000,
            ),
          ],
          memberNames: {'a': 'Nurlan', 'b': 'Komil'},
        ),
      ),
    );
    expect(find.text('To pay'), findsOneWidget);
    expect(find.text('-30,000 UZS'), findsNWidgets(2));
    expect(find.text('-50,000 UZS'), findsOneWidget);
    expect(find.text('+20,000 UZS'), findsOneWidget);
    expect(find.text('Komil owes Nurlan'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: MemberBalanceLedgerScreen(groupId: 'flat-1', memberId: 'x'),
      ),
    );
    expect(find.text('This roommate is not in the group.'), findsOneWidget);
  });

  test('settlement export text lists balances and who pays whom', () {
    final text = ExportSettlementScreen.buildText(
      groupName: 'Flat 1',
      balances: const [
        BalanceSummary(
          groupId: 'flat-1',
          memberId: 'a',
          memberName: 'Nurlan',
          totalPaidUzs: 100000,
          totalShareUzs: 50000,
        ),
        BalanceSummary(
          groupId: 'flat-1',
          memberId: 'b',
          memberName: 'Komil',
          totalPaidUzs: 0,
          totalShareUzs: 50000,
        ),
      ],
      debts: const [debtBA],
      memberNames: const {'a': 'Nurlan', 'b': 'Komil'},
      generatedAt: DateTime(2026, 12, 13, 9, 30),
    );
    expect(
      text,
      'SplitSplit settlement: Flat 1\n'
      'Generated: 2026-12-13 09:30\n'
      '\n'
      'Net balances:\n'
      '- Nurlan: +50,000 UZS (to receive)\n'
      '- Komil: -50,000 UZS (to pay)\n'
      '\n'
      'Who pays whom:\n'
      '- Komil pays Nurlan 50,000 UZS\n'
      '\n'
      'Payments happen outside SplitSplit (cash, Click or Payme).',
    );
    expect(
      ExportSettlementScreen.buildText(
        groupName: 'Flat 1',
        balances: const [],
        debts: const [],
        memberNames: const {},
        generatedAt: DateTime(2026, 12, 13),
      ),
      contains('Everyone is settled up.'),
    );
  });

  group('RepaymentStorageService', () {
    const key = RepaymentStorageService.storageKey;

    test('returns an empty list when nothing is saved', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await RepaymentStorageService().loadRepayments(), isEmpty);
    });

    test('saves and loads repayments with the same values', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = RepaymentStorageService();
      await storage.saveRepayments([
        repayment(),
        repayment(id: 'payment-2', from: 'c', amount: 1),
      ]);

      // A new service instance reads what the first one saved.
      final loaded = await RepaymentStorageService().loadRepayments();
      expect(loaded.map((r) => r.toJson()).toList(), [
        repayment().toJson(),
        repayment(id: 'payment-2', from: 'c', amount: 1).toJson(),
      ]);

      await storage.saveRepayments(const []);
      expect(await storage.loadRepayments(), isEmpty);
    });

    test('rejects broken saved data instead of dropping it', () async {
      final storage = RepaymentStorageService();

      SharedPreferences.setMockInitialValues({key: 'not json'});
      await expectLater(storage.loadRepayments(), throwsFormatException);

      SharedPreferences.setMockInitialValues({key: '{"id": "x"}'});
      await expectLater(storage.loadRepayments(), throwsFormatException);

      final fractional = repayment().toJson()..['amountUzs'] = 50000.5;
      SharedPreferences.setMockInitialValues({
        key: jsonEncode([fractional]),
      });
      await expectLater(storage.loadRepayments(), throwsFormatException);

      final selfPayment = repayment().toJson()..['toMemberId'] = 'b';
      SharedPreferences.setMockInitialValues({
        key: jsonEncode([selfPayment]),
      });
      await expectLater(storage.loadRepayments(), throwsFormatException);
    });
  });

  group('BalanceNotifier persistence', () {
    const key = RepaymentStorageService.storageKey;
    final expenses = [
      Expense(
        id: 'exp-1',
        groupId: 'flat-1',
        title: 'Groceries',
        amountUzs: 200000,
        category: ExpenseCategory.groceries,
        paidBy: 'a',
        sharedWith: const ['a', 'b', 'c', 'd'],
        createdAt: DateTime.utc(2026, 12, 1),
      ),
    ];

    Future<List<dynamic>> savedJson() async {
      final prefs = await SharedPreferences.getInstance();
      return jsonDecode(prefs.getString(key)!) as List<dynamic>;
    }

    test('loads saved repayments when the app starts', () async {
      SharedPreferences.setMockInitialValues({
        key: jsonEncode([repayment().toJson()]),
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(balanceProvider.notifier).loaded;
      expect(container.read(balanceProvider).map((r) => r.toJson()).toList(), [
        repayment().toJson(),
      ]);
    });

    test('saves every add and remove so they survive a restart', () async {
      final first = ProviderContainer();
      final notifier = first.read(balanceProvider.notifier);
      await notifier.addRepayment(repayment(), expenses: expenses);
      expect(await savedJson(), [repayment().toJson()]);
      first.dispose();

      // A new container plays the role of a restarted app.
      final second = ProviderContainer();
      addTearDown(second.dispose);
      final restarted = second.read(balanceProvider.notifier);
      await restarted.loaded;
      expect(second.read(balanceProvider).single.id, 'payment-1');

      await restarted.removeRepayment('payment-1');
      expect(await savedJson(), isEmpty);
    });

    test('retries a failed (offline) load before saving', () async {
      final storage = _FlakyRepaymentStorage(
        failingLoads: 1,
        remote: [repayment(id: 'remote-1', amount: 10000)],
      );
      final container = ProviderContainer(
        overrides: [repaymentStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      final notifier = container.read(balanceProvider.notifier);
      await notifier.loaded;
      expect(container.read(balanceProvider), isEmpty);

      // Back online: recording a repayment loads first, then saves both.
      await notifier.addRepayment(repayment(amount: 20000), expenses: expenses);
      expect(storage.loadCalls, 2);
      expect(storage.saved!.map((r) => r.id), ['remote-1', 'payment-1']);
      expect(container.read(balanceProvider).length, 2);
    });

    test('never saves while still offline, then saves when back', () async {
      final storage = _FlakyRepaymentStorage(failingLoads: 2);
      final container = ProviderContainer(
        overrides: [repaymentStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      final notifier = container.read(balanceProvider.notifier);

      await notifier.addRepayment(repayment(), expenses: expenses);
      expect(storage.saved, isNull);
      expect(container.read(balanceProvider).single.id, 'payment-1');

      // Next change: the load works now, so the full list is saved.
      await notifier.removeRepayment('payment-1');
      expect(storage.loadCalls, 3);
      expect(storage.saved, isEmpty);
    });

    test('keeps damaged saved data instead of overwriting it', () async {
      SharedPreferences.setMockInitialValues({key: 'not json'});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container
          .read(balanceProvider.notifier)
          .addRepayment(repayment(), expenses: expenses);
      expect(container.read(balanceProvider).length, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(key), 'not json');
    });
  });

  testWidgets('BalanceBadge colours +, - and settled UZS amounts', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              BalanceBadge(amountUzs: 150000),
              BalanceBadge(amountUzs: -50000),
              BalanceBadge(amountUzs: 0),
            ],
          ),
        ),
      ),
    );
    final context = tester.element(find.byType(Column));
    Color colorOf(String text) =>
        tester.widget<Text>(find.text(text)).style!.color!;

    expect(colorOf('+150,000 UZS'), Colors.green.shade800);
    expect(colorOf('-50,000 UZS'), Theme.of(context).colorScheme.error);
    expect(colorOf('0 UZS'), Theme.of(context).colorScheme.onSurface);
    expect(colorOf('+150,000 UZS'), isNot(colorOf('-50,000 UZS')));
  });
}

/// Storage fake: the first [failingLoads] loads throw like a lost
/// connection, later loads return [remote]. Remembers the last saved list.
class _FlakyRepaymentStorage extends RepaymentStorageService {
  int failingLoads;
  final List<Repayment> remote;
  int loadCalls = 0;
  List<Repayment>? saved;

  _FlakyRepaymentStorage({required this.failingLoads, this.remote = const []});

  @override
  Future<List<Repayment>> loadRepayments() async {
    loadCalls++;
    if (failingLoads > 0) {
      failingLoads--;
      throw Exception('No internet connection');
    }
    return remote;
  }

  @override
  Future<void> saveRepayments(List<Repayment> repayments) async {
    saved = List.of(repayments);
  }
}
