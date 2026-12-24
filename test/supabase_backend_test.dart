import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:split_split/app_router.dart';
import 'package:split_split/data/supabase/backend_client.dart';
import 'package:split_split/data/supabase/supabase_storage_adapters.dart';
import 'package:split_split/main.dart';
import 'package:split_split/models/expense.dart';
import 'package:split_split/models/group.dart';
import 'package:split_split/models/repayment.dart';
import 'package:split_split/models/roommate.dart';
import 'package:split_split/state/ai_settings_provider.dart';
import 'package:split_split/state/auth_provider.dart';

class _UserRecord {
  final AppUser user;
  final String password;

  const _UserRecord({required this.user, required this.password});
}

/// In-memory [BackendClient] implementing the same ownership, invite-code,
/// username-lookup, and diff-sync semantics as `supabase/schema.sql`.
class _InMemoryBackendClient implements BackendClient {
  final Map<String, _UserRecord> _usersByEmail = {};
  final Map<String, Group> _groups = {};
  final Map<String, Roommate> _members = {};
  final Map<String, String> _memberUserIds = {};
  final Map<String, ActivityLogItem> _logs = {};
  final Map<String, Expense> _expenses = {};
  final Map<String, Repayment> _repayments = {};

  final _authController = StreamController<AppUser?>.broadcast();
  AppUser? _currentUser;
  int _nextUserNum = 0;
  final List<void Function()> _listeners = [];

  @override
  AppUser? get currentUser => _currentUser;

  /// Simulates persisting a session across app restarts.
  AppUser? persistedSessionUser;

  void _notifyRealtime() {
    for (final cb in List<void Function()>.from(_listeners)) {
      cb();
    }
  }

  String _cleanUsername(String raw) =>
      raw.trim().toLowerCase().replaceFirst(RegExp(r'^@+'), '');

  bool _isMember(String groupId, String userId) {
    final g = _groups[groupId];
    if (g != null && g.ownerId == userId) return true;
    return _members.values.any(
      (m) => m.groupId == groupId && _memberUserIds[m.id] == userId,
    );
  }

  Set<String> _myGroupIds() {
    final uid = _currentUser?.id;
    if (uid == null) return const {};
    return {
      for (final g in _groups.values)
        if (_isMember(g.id, uid)) g.id,
    };
  }

  @override
  Future<AppUser?> restoreSession() async {
    _currentUser = persistedSessionUser;
    return _currentUser;
  }

  @override
  Stream<AppUser?> authStateChanges() => _authController.stream;

  @override
  Future<AuthSignUpResult> signUp({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanUsername = _cleanUsername(username);
    if (_usersByEmail.containsKey(cleanEmail)) {
      throw Exception('Email already registered');
    }
    if (_usersByEmail.values
        .any((u) => u.user.username == cleanUsername)) {
      throw Exception('Username already taken');
    }
    _nextUserNum += 1;
    final user = AppUser(
      id: 'user-$_nextUserNum',
      email: cleanEmail,
      username: cleanUsername,
      displayName: displayName.trim(),
    );
    _usersByEmail[cleanEmail] = _UserRecord(user: user, password: password);
    _currentUser = user;
    persistedSessionUser = user;
    _authController.add(user);
    return AuthSignUpResult(user: user);
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final record = _usersByEmail[email.trim().toLowerCase()];
    if (record == null || record.password != password) {
      throw Exception('Invalid email or password');
    }
    _currentUser = record.user;
    persistedSessionUser = record.user;
    _authController.add(record.user);
    return record.user;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    persistedSessionUser = null;
    _authController.add(null);
  }

  @override
  Future<Group> createGroupWithOwner(Group group) async {
    final user = _currentUser;
    if (user == null) throw Exception('You must be signed in');
    final created = group.copyWith(
      ownerId: user.id,
      inviteCode:
          group.inviteCode.isNotEmpty ? group.inviteCode : generateInviteCode(),
      memberCount: 1,
    );
    _groups[created.id] = created;
    final ownerMember = Roommate(
      id: memberIdForUser(created.id, user.id),
      groupId: created.id,
      name: user.displayName,
      telegramUsername: user.username,
    );
    _members[ownerMember.id] = ownerMember;
    _memberUserIds[ownerMember.id] = user.id;
    final log = ActivityLogItem(
      id: 'act-create-${created.id}',
      groupId: created.id,
      message: 'Created apartment group "${created.name}"',
      timestamp: DateTime.now(),
    );
    _logs[log.id] = log;
    _notifyRealtime();
    return created;
  }

  @override
  Future<Group> joinGroupByCode(String inviteCode) async {
    final user = _currentUser;
    if (user == null) throw Exception('You must be signed in');
    final code = inviteCode.trim().toUpperCase();
    Group? matched;
    for (final g in _groups.values) {
      if (!g.isArchived && g.inviteCode.toUpperCase() == code) {
        matched = g;
        break;
      }
    }
    if (matched == null) {
      throw Exception('Group not found for that invite code');
    }
    final memberId = memberIdForUser(matched.id, user.id);
    _members.putIfAbsent(
      memberId,
      () => Roommate(
        id: memberId,
        groupId: matched!.id,
        name: user.displayName,
        telegramUsername: user.username,
      ),
    );
    _memberUserIds[memberId] = user.id;
    final count = _members.values.where((m) => m.groupId == matched!.id).length;
    final updated = matched.copyWith(memberCount: count);
    _groups[updated.id] = updated;
    _notifyRealtime();
    return updated;
  }

  @override
  Future<Roommate> addMemberByUsername({
    required String groupId,
    required String username,
  }) async {
    final user = _currentUser;
    if (user == null) throw Exception('You must be signed in');
    final group = _groups[groupId];
    if (group == null) throw Exception('Group not found');
    if (group.ownerId != user.id) {
      throw Exception('Only the group owner can add members');
    }
    final clean = _cleanUsername(username);
    _UserRecord? target;
    for (final rec in _usersByEmail.values) {
      if (rec.user.username == clean) {
        target = rec;
        break;
      }
    }
    if (target == null) {
      throw Exception('No user found with that username');
    }
    final memberId = memberIdForUser(groupId, target.user.id);
    final member = Roommate(
      id: memberId,
      groupId: groupId,
      name: target.user.displayName,
      telegramUsername: target.user.username,
    );
    _members[memberId] = member;
    _memberUserIds[memberId] = target.user.id;
    final count = _members.values.where((m) => m.groupId == groupId).length;
    _groups[groupId] = group.copyWith(memberCount: count);
    _notifyRealtime();
    return member;
  }

  @override
  Future<List<Group>> fetchGroups() async {
    final ids = _myGroupIds();
    return [
      for (final g in _groups.values)
        if (ids.contains(g.id)) g,
    ];
  }

  @override
  Future<void> syncGroups(List<Group> groups, Set<String> knownIds) async {
    final currentIds = {for (final g in groups) g.id};
    for (final id in knownIds.difference(currentIds)) {
      _groups.remove(id);
    }
    for (final g in groups) {
      _groups[g.id] = g;
    }
  }

  @override
  Future<List<ActivityLogItem>> fetchActivityLogs() async {
    final ids = _myGroupIds();
    return [
      for (final l in _logs.values)
        if (ids.contains(l.groupId)) l,
    ];
  }

  @override
  Future<void> syncActivityLogs(
    List<ActivityLogItem> logs,
    Set<String> knownIds,
  ) async {
    final currentIds = {for (final l in logs) l.id};
    for (final id in knownIds.difference(currentIds)) {
      _logs.remove(id);
    }
    for (final l in logs) {
      _logs[l.id] = l;
    }
  }

  @override
  Future<List<Roommate>> fetchMembers() async {
    final ids = _myGroupIds();
    return [
      for (final m in _members.values)
        if (ids.contains(m.groupId)) m,
    ];
  }

  @override
  Future<void> syncMembers(
    List<Roommate> members,
    Set<String> knownIds,
  ) async {
    final currentIds = {for (final m in members) m.id};
    for (final id in knownIds.difference(currentIds)) {
      _members.remove(id);
      _memberUserIds.remove(id);
    }
    for (final m in members) {
      _members[m.id] = m;
    }
  }

  @override
  Future<List<Expense>> fetchExpenses() async {
    final ids = _myGroupIds();
    return [
      for (final e in _expenses.values)
        if (ids.contains(e.groupId)) e,
    ];
  }

  @override
  Future<void> syncExpenses(
    List<Expense> expenses,
    Set<String> knownIds,
  ) async {
    final currentIds = {for (final e in expenses) e.id};
    for (final id in knownIds.difference(currentIds)) {
      _expenses.remove(id);
    }
    for (final e in expenses) {
      _expenses[e.id] = e;
    }
  }

  @override
  Future<List<Repayment>> fetchRepayments() async {
    final ids = _myGroupIds();
    return [
      for (final r in _repayments.values)
        if (ids.contains(r.groupId)) r,
    ];
  }

  @override
  Future<void> syncRepayments(
    List<Repayment> repayments,
    Set<String> knownIds,
  ) async {
    final currentIds = {for (final r in repayments) r.id};
    for (final id in knownIds.difference(currentIds)) {
      _repayments.remove(id);
    }
    for (final r in repayments) {
      _repayments[r.id] = r;
    }
  }

  @override
  void Function()? subscribeChanges(void Function() onRemoteChange) {
    _listeners.add(onRemoteChange);
    return () => _listeners.remove(onRemoteChange);
  }

  void dispose() {
    _authController.close();
  }
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

void main() {
  group('Supabase auth, ownership, invites & per-user scoping', () {
    late _InMemoryBackendClient backend;

    setUp(() {
      backend = _InMemoryBackendClient();
    });

    tearDown(() {
      backend.dispose();
    });

    test('sign up, create group as owner, join by code, add by username', () async {
      final u1 = (await backend.signUp(
        email: 'u1@test.uz',
        password: 'password1',
        username: 'komil',
        displayName: 'Komil',
      ))
          .user!;
      final group = await backend.createGroupWithOwner(
        Group(
          id: 'flat-1',
          name: 'Flat 1',
          flatNumber: '12',
          monthlyBudgetUzs: 4000000,
          createdAt: DateTime(2026, 12, 1),
        ),
      );
      expect(group.ownerId, u1.id);
      expect(group.inviteCode.length, 6);

      // Register u2 and u3
      await backend.signUp(
        email: 'u2@test.uz',
        password: 'password2',
        username: 'mavluda',
        displayName: 'Mavluda',
      );
      // u2 joins using lowercase invite code
      final joined = await backend.joinGroupByCode(group.inviteCode.toLowerCase());
      expect(joined.id, group.id);
      expect(joined.memberCount, 2);

      // Invalid invite code fails cleanly
      expect(
        () => backend.joinGroupByCode('BAD999'),
        throwsA(isA<Exception>()),
      );

      // Non-owner cannot add by username
      await backend.signUp(
        email: 'u3@test.uz',
        password: 'password3',
        username: 'nurlan',
        displayName: 'Nurlan',
      );
      await backend.signIn(email: 'u2@test.uz', password: 'password2');
      expect(
        () => backend.addMemberByUsername(
          groupId: group.id,
          username: '@nurlan',
        ),
        throwsA(isA<Exception>()),
      );

      // Owner adds u3 by @username
      await backend.signIn(email: 'u1@test.uz', password: 'password1');
      final added = await backend.addMemberByUsername(
        groupId: group.id,
        username: '@nurlan',
      );
      expect(added.name, 'Nurlan');
      expect((await backend.fetchMembers()).length, 3);
    });

    test('diff-based storage sync does not wipe concurrent remote additions',
        () async {
      await backend.signUp(
        email: 'a@test.uz',
        password: 'password1',
        username: 'alice',
        displayName: 'Alice',
      );
      final group = await backend.createGroupWithOwner(
        Group(
          id: 'g1',
          name: 'G1',
          flatNumber: '1',
          monthlyBudgetUzs: 1000000,
          createdAt: DateTime(2026, 12, 1),
        ),
      );
      final knownGroups = {group.id};
      final expStorage = SupabaseExpenseStorage(
        backend,
        knownGroupIds: knownGroups,
      );

      final e1 = Expense(
        id: 'e1',
        groupId: 'g1',
        title: 'Bread',
        amountUzs: 10000,
        category: ExpenseCategory.groceries,
        paidBy: memberIdForUser('g1', backend.currentUser!.id),
        sharedWith: [memberIdForUser('g1', backend.currentUser!.id)],
        createdAt: DateTime(2026, 12, 1),
      );
      await expStorage.saveExpenses([e1]);

      // Simulate another roommate adding e2 directly on the backend.
      final e2 = e1.copyWith(id: 'e2', title: 'Milk');
      await backend.syncExpenses([e1, e2], {'e1'});

      // First client deletes e1 locally (never knew about e2) -> e2 survives!
      await expStorage.saveExpenses([]);
      final remaining = await backend.fetchExpenses();
      expect(remaining.map((e) => e.id).toList(), ['e2']);

      // Hardcoded demo expenses for chilonzor-flat-42 are never uploaded.
      await expStorage.saveExpenses([
        e2,
        e1.copyWith(id: 'demo-exp', groupId: 'chilonzor-flat-42'),
      ]);
      final afterDemo = await backend.fetchExpenses();
      expect(afterDemo.map((e) => e.id).toList(), ['e2']);
    });

    testWidgets(
        'redirects logged-out user to Sign In and restores persisted session',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: buildSupabaseOverrides(backend),
          child: const SplitSplitApp(),
        ),
      );
      await _settle(tester);
      expect(find.text('Sign In'), findsWidgets);
      expect(find.text('Sign Up'), findsOneWidget);

      // Register user -> redirects automatically to My Apartment Groups
      await tester.tap(find.text('Sign Up'));
      await _settle(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'Komil',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Username'),
        'komil_q',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'komil@test.uz',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'secret123',
      );
      await tester.tap(find.text('Create Account'));
      await _settle(tester);
      expect(find.text('My Apartment Groups'), findsOneWidget);

      // Restart app with persisted session -> skips Sign In
      await tester.pumpWidget(
        ProviderScope(
          overrides: buildSupabaseOverrides(backend),
          child: const SplitSplitApp(),
        ),
      );
      await _settle(tester);
      expect(find.text('My Apartment Groups'), findsOneWidget);
      expect(find.text('Create Account'), findsNothing);
    });

    testWidgets(
        '4-member scenario: member sees all expenses, only own debts to pay, locked payer, and own repayments',
        (tester) async {
      // Seed 4 users
      final u1 = (await backend.signUp(
        email: 'u1@test.uz',
        password: 'password',
        username: 'user1',
        displayName: 'User One',
      ))
          .user!;
      final u2 = (await backend.signUp(
        email: 'u2@test.uz',
        password: 'password',
        username: 'user2',
        displayName: 'User Two',
      ))
          .user!;
      final u3 = (await backend.signUp(
        email: 'u3@test.uz',
        password: 'password',
        username: 'user3',
        displayName: 'User Three',
      ))
          .user!;
      final u4 = (await backend.signUp(
        email: 'u4@test.uz',
        password: 'password',
        username: 'user4',
        displayName: 'User Four',
      ))
          .user!;

      await backend.signIn(email: 'u1@test.uz', password: 'password');
      final group = await backend.createGroupWithOwner(
        Group(
          id: 'flat-4',
          name: 'Student Flat',
          flatNumber: '42',
          monthlyBudgetUzs: 4000000,
          createdAt: DateTime(2026, 12, 1),
        ),
      );
      await backend.addMemberByUsername(groupId: group.id, username: 'user2');
      await backend.addMemberByUsername(groupId: group.id, username: 'user3');
      await backend.addMemberByUsername(groupId: group.id, username: 'user4');

      final m1 = memberIdForUser(group.id, u1.id);
      final m2 = memberIdForUser(group.id, u2.id);
      final m3 = memberIdForUser(group.id, u3.id);
      final m4 = memberIdForUser(group.id, u4.id);

      // Expense 1: 200,000 UZS split among all 4 (50,000 each)
      // Expense 2: 100,000 UZS split ONLY between u1 and u2 (u3/u4 owe 0)
      await backend.syncExpenses([
        Expense(
          id: 'e-all',
          groupId: group.id,
          title: 'Shared Bazaar',
          amountUzs: 200000,
          category: ExpenseCategory.groceries,
          paidBy: m1,
          sharedWith: [m1, m2, m3, m4],
          createdAt: DateTime(2026, 12, 2),
        ),
        Expense(
          id: 'e-12',
          groupId: group.id,
          title: 'Private Dinner',
          amountUzs: 100000,
          category: ExpenseCategory.groceries,
          paidBy: m1,
          sharedWith: [m1, m2],
          createdAt: DateTime(2026, 12, 3),
        ),
      ], {});

      // Seed repayments: u2->u1 (should be hidden from u3) and u3->u1 (visible)
      await backend.syncRepayments([
        Repayment(
          id: 'r-21',
          groupId: group.id,
          fromMemberId: m2,
          toMemberId: m1,
          amountUzs: 50000,
          methodNote: 'Click',
          createdAt: DateTime(2026, 12, 4),
        ),
        Repayment(
          id: 'r-31',
          groupId: group.id,
          fromMemberId: m3,
          toMemberId: m1,
          amountUzs: 20000,
          methodNote: 'Cash',
          createdAt: DateTime(2026, 12, 5),
        ),
      ], {});

      // Sign in as User 3
      await backend.signIn(email: 'u3@test.uz', password: 'password');
      await tester.pumpWidget(
        ProviderScope(
          overrides: buildSupabaseOverrides(backend),
          child: const SplitSplitApp(),
        ),
      );
      await _settle(tester);

      // Open group dashboard -> shows live total 300,000 UZS & User 3 net -30,000
      await tester.tap(find.text('Student Flat'));
      await _settle(tester);
      expect(find.text('300,000 UZS'), findsOneWidget);
      expect(find.text('-30,000 UZS to pay'), findsOneWidget);
      // Non-owner does not see Edit Group icon
      expect(find.byTooltip('Edit Group'), findsNothing);

      // Expenses screen shows ALL group expenses (including Private Dinner)
      await tester.tap(find.text('Expenses'));
      await _settle(tester);
      expect(find.text('Shared Bazaar'), findsOneWidget);
      expect(find.text('Private Dinner'), findsOneWidget);

      // Back to dashboard -> Settle Up shows ONLY User 3's debt (30,000 left)
      await tester.pageBack();
      await _settle(tester);
      await tester.tap(find.text('Settle Up').first);
      await _settle(tester);
      expect(find.text('User Three owes User One'), findsOneWidget);
      expect(find.text('30,000 UZS'), findsOneWidget);
      expect(find.text('User Two owes User One'), findsNothing);
      expect(find.text('User Four owes User One'), findsNothing);

      // Repayment history shows only User 3's own repayment, not User 2's
      await tester.tap(find.byTooltip('Repayment history'));
      await _settle(tester);
      expect(find.text('User Three paid User One'), findsOneWidget);
      expect(find.text('User Two paid User One'), findsNothing);

      // Record Repayment dropdown for Payer is locked to User Three
      await tester.pageBack();
      await _settle(tester);
      await tester.tap(find.text('Record Repayment'));
      await _settle(tester);
      final payerDropdown = tester.widget<DropdownButtonFormField<String>>(
        find.byType(DropdownButtonFormField<String>).first,
      );
      expect(payerDropdown.onChanged, isNull);
    });

    testWidgets(
        'member not included in an expense still sees it, with settled Settle Up',
        (tester) async {
      final u1 = (await backend.signUp(
        email: 'o1@test.uz',
        password: 'password',
        username: 'owner1',
        displayName: 'Owner',
      ))
          .user!;
      final u2 = (await backend.signUp(
        email: 'o2@test.uz',
        password: 'password',
        username: 'other2',
        displayName: 'Other',
      ))
          .user!;
      final u3 = (await backend.signUp(
        email: 'o3@test.uz',
        password: 'password',
        username: 'bystander',
        displayName: 'Bystander',
      ))
          .user!;

      await backend.signIn(email: 'o1@test.uz', password: 'password');
      final group = await backend.createGroupWithOwner(
        Group(
          id: 'flat-b',
          name: 'B Flat',
          flatNumber: '5',
          monthlyBudgetUzs: 2000000,
          createdAt: DateTime(2026, 12, 1),
        ),
      );
      await backend.addMemberByUsername(groupId: group.id, username: 'other2');
      await backend.addMemberByUsername(
        groupId: group.id,
        username: 'bystander',
      );

      final m1 = memberIdForUser(group.id, u1.id);
      final m2 = memberIdForUser(group.id, u2.id);
      await backend.syncExpenses([
        Expense(
          id: 'e-only12',
          groupId: group.id,
          title: 'Two-person Lunch',
          amountUzs: 80000,
          category: ExpenseCategory.groceries,
          paidBy: m1,
          sharedWith: [m1, m2],
          createdAt: DateTime(2026, 12, 2),
        ),
      ], {});
      expect(memberIdForUser(group.id, u3.id), isNot(m1));

      await backend.signIn(email: 'o3@test.uz', password: 'password');
      await tester.pumpWidget(
        ProviderScope(
          overrides: buildSupabaseOverrides(backend),
          child: const SplitSplitApp(),
        ),
      );
      await _settle(tester);
      await tester.tap(find.text('B Flat'));
      await _settle(tester);
      await tester.tap(find.text('Expenses'));
      await _settle(tester);
      expect(find.text('Two-person Lunch'), findsOneWidget);

      await tester.pageBack();
      await _settle(tester);
      await tester.tap(find.text('Settle Up').first);
      await _settle(tester);
      expect(find.textContaining('Everyone is settled up'), findsOneWidget);
    });

    test('duplicate username registration is rejected cleanly', () async {
      await backend.signUp(
        email: 'first@test.uz',
        password: 'password1',
        username: 'komil',
        displayName: 'Komil',
      );
      await backend.signOut();

      await expectLater(
        () => backend.signUp(
          email: 'second@test.uz',
          password: 'password2',
          username: '@KOMIL',
          displayName: 'Second Komil',
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Username already taken'),
          ),
        ),
      );
      // Rejected signup must not leave the second user signed in.
      expect(backend.currentUser, isNull);
    });

    testWidgets(
        'activity log displays added expenses and recorded repayments under filter tabs',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: createAppRouter(
              initialLocation: '/groups/chilonzor-flat-42',
            ),
          ),
        ),
      );
      await _settle(tester);

      // Add an expense through the UI route.
      await tester.tap(find.text('Add Expense'));
      await _settle(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Expense Title'),
        'Cleaning Soap',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount (UZS)'),
        '40000',
      );
      final saveExpenseBtn = find.text('Save Expense');
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await _settle(tester);
      await tester.tap(saveExpenseBtn);
      await _settle(tester);

      // Navigate back to dashboard (AddExpense popped to Expenses list).
      await tester.pageBack();
      await _settle(tester);

      // Record a repayment through the UI route.
      await tester.tap(find.text('Settle Up').first);
      await _settle(tester);
      await tester.tap(find.text('Nurlan owes Komil'));
      await _settle(tester);
      await tester.tap(find.text('Save Repayment'));
      await _settle(tester);

      // Navigate back to dashboard and open Activity Log.
      await tester.pageBack();
      await _settle(tester);
      await tester.tap(find.byTooltip('Activity Log'));
      await _settle(tester);

      // Filter by Expenses.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Expenses'));
      await _settle(tester);
      expect(
        find.text('Expense added: Cleaning Soap (40,000 UZS)'),
        findsOneWidget,
      );

      // Filter by Repayments.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Repayments'));
      await _settle(tester);
      expect(
        find.textContaining('Repayment recorded: Nurlan paid Komil'),
        findsOneWidget,
      );
    });

    testWidgets(
        'updating appSettingsProvider themeMode updates MaterialApp themeMode',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SplitSplitApp(),
        ),
      );
      await _settle(tester);

      await container
          .read(appSettingsProvider.notifier)
          .updateSettings(themeMode: ThemeMode.dark);
      await _settle(tester);

      final materialApp =
          tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, ThemeMode.dark);
    });
  });
}
