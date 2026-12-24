import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/expense.dart';
import '../../models/group.dart';
import '../../models/repayment.dart';
import '../../models/roommate.dart';

/// Deterministic member row ID linking a Supabase auth user to a group.
/// Matches the SQL RLS/RPC format `group_id || '__' || auth.uid()`.
String memberIdForUser(String groupId, String userId) => '${groupId}__$userId';

/// Authenticated user account profile loaded from Supabase Auth + `profiles`.
class AppUser {
  final String id;
  final String email;
  final String username;
  final String displayName;

  const AppUser({
    required this.id,
    required this.email,
    required this.username,
    required this.displayName,
  });
}

/// Result of registering a new account.
class AuthSignUpResult {
  final AppUser? user;
  final bool needsEmailConfirmation;

  const AuthSignUpResult({
    this.user,
    this.needsEmailConfirmation = false,
  });
}

/// Abstraction over the remote backend (Supabase in production, in-memory fake
/// in tests).
abstract class BackendClient {
  AppUser? get currentUser;

  Future<AppUser?> restoreSession();

  Stream<AppUser?> authStateChanges();

  Future<AuthSignUpResult> signUp({
    required String email,
    required String password,
    required String username,
    required String displayName,
  });

  Future<AppUser> signIn({
    required String email,
    required String password,
  });

  Future<void> signOut();

  Future<Group> createGroupWithOwner(Group group);

  Future<Group> joinGroupByCode(String inviteCode);

  Future<Roommate> addMemberByUsername({
    required String groupId,
    required String username,
  });

  Future<List<Group>> fetchGroups();

  Future<void> syncGroups(List<Group> groups, Set<String> knownIds);

  Future<List<ActivityLogItem>> fetchActivityLogs();

  Future<void> syncActivityLogs(
    List<ActivityLogItem> logs,
    Set<String> knownIds,
  );

  Future<List<Roommate>> fetchMembers();

  Future<void> syncMembers(List<Roommate> members, Set<String> knownIds);

  Future<List<Expense>> fetchExpenses();

  Future<void> syncExpenses(List<Expense> expenses, Set<String> knownIds);

  Future<List<Repayment>> fetchRepayments();

  Future<void> syncRepayments(
    List<Repayment> repayments,
    Set<String> knownIds,
  );

  /// Subscribes to live table changes. Returns a cancel callback.
  void Function()? subscribeChanges(void Function() onRemoteChange);
}

/// Production [BackendClient] backed by Supabase Auth, Postgres, and Realtime.
class SupabaseBackendClient implements BackendClient {
  final SupabaseClient _client;
  AppUser? _cachedUser;

  SupabaseBackendClient(this._client);

  @override
  AppUser? get currentUser => _cachedUser;

  String _cleanUsername(String raw) =>
      raw.trim().toLowerCase().replaceFirst(RegExp(r'^@+'), '');

  String _friendlyError(Object error) {
    if (error is AuthException) return error.message;
    if (error is PostgrestException) return error.message;
    return error.toString().replaceFirst('Exception: ', '');
  }

  Future<AppUser> _loadProfile(User authUser) async {
    final fallbackUsername =
        _cleanUsername((authUser.userMetadata?['username'] as String?) ??
            (authUser.email ?? authUser.id).split('@').first);
    final fallbackName =
        ((authUser.userMetadata?['display_name'] as String?) ?? '').trim();

    try {
      final row = await _client
          .from('profiles')
          .select()
          .eq('id', authUser.id)
          .maybeSingle();
      if (row != null) {
        final user = AppUser(
          id: authUser.id,
          email: authUser.email ?? '',
          username: (row['username'] as String?) ?? fallbackUsername,
          displayName: (row['display_name'] as String?) ??
              (fallbackName.isNotEmpty ? fallbackName : fallbackUsername),
        );
        _cachedUser = user;
        return user;
      }
    } catch (_) {
      // Fall back to auth metadata if profile query fails momentarily.
    }

    final user = AppUser(
      id: authUser.id,
      email: authUser.email ?? '',
      username: fallbackUsername,
      displayName: fallbackName.isNotEmpty ? fallbackName : fallbackUsername,
    );
    _cachedUser = user;
    return user;
  }

  @override
  Future<AppUser?> restoreSession() async {
    final session = _client.auth.currentSession;
    if (session == null) {
      _cachedUser = null;
      return null;
    }
    return _loadProfile(session.user);
  }

  @override
  Stream<AppUser?> authStateChanges() {
    return _client.auth.onAuthStateChange.asyncMap((event) async {
      final user = event.session?.user;
      if (user == null) {
        _cachedUser = null;
        return null;
      }
      return _loadProfile(user);
    });
  }

  @override
  Future<AuthSignUpResult> signUp({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    final cleanUsername = _cleanUsername(username);
    final cleanName = displayName.trim();
    try {
      var usernameTaken = false;
      try {
        final res = await _client.rpc(
          'is_username_taken',
          params: {'target_username': cleanUsername},
        );
        usernameTaken = res == true;
      } catch (_) {
        // Ignore if the optional RPC hasn't been deployed to Supabase yet.
      }
      if (usernameTaken) {
        throw Exception('Username "$cleanUsername" is already taken.');
      }

      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'username': cleanUsername,
          'display_name': cleanName,
        },
      );
      final authUser = response.user;
      if (authUser == null) {
        throw Exception('Sign up failed. Please try again.');
      }
      if (response.session == null) {
        return const AuthSignUpResult(needsEmailConfirmation: true);
      }

      // Prefer the row created by the `handle_new_user()` trigger so a
      // suffixed username never triggers a duplicate-key upsert error.
      final existing = await _client
          .from('profiles')
          .select()
          .eq('id', authUser.id)
          .maybeSingle();

      String savedUsername = cleanUsername;
      String savedName = cleanName;
      if (existing != null) {
        savedUsername = (existing['username'] as String?) ?? cleanUsername;
        savedName = (existing['display_name'] as String?) ?? cleanName;
      } else {
        try {
          await _client.from('profiles').insert({
            'id': authUser.id,
            'username': cleanUsername,
            'display_name': cleanName,
          });
        } on PostgrestException catch (error) {
          if (error.code == '23505') {
            savedUsername =
                '${cleanUsername}_${authUser.id.replaceAll('-', '').substring(0, 4)}';
            await _client.from('profiles').insert({
              'id': authUser.id,
              'username': savedUsername,
              'display_name': cleanName,
            });
          } else {
            rethrow;
          }
        }
      }

      final appUser = AppUser(
        id: authUser.id,
        email: authUser.email ?? email.trim(),
        username: savedUsername,
        displayName: savedName,
      );
      _cachedUser = appUser;
      return AuthSignUpResult(user: appUser);
    } catch (error) {
      throw Exception(_friendlyError(error));
    }
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final authUser = response.user;
      if (authUser == null) {
        throw Exception('Sign in failed. Please check your credentials.');
      }
      return await _loadProfile(authUser);
    } catch (error) {
      throw Exception(_friendlyError(error));
    }
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
    _cachedUser = null;
  }

  @override
  Future<Group> createGroupWithOwner(Group group) async {
    final user = _cachedUser ?? await restoreSession();
    if (user == null) {
      throw Exception('You must be signed in to create a group.');
    }

    final created = group.copyWith(
      ownerId: user.id,
      inviteCode:
          group.inviteCode.isNotEmpty ? group.inviteCode : generateInviteCode(),
      memberCount: 1,
    );

    try {
      await _client.from('groups').insert(_groupToRow(created));

      final ownerMember = Roommate(
        id: memberIdForUser(created.id, user.id),
        groupId: created.id,
        name: user.displayName,
        telegramUsername: user.username,
      );
      await _client.from('group_members').insert(
            _memberToRow(ownerMember, userId: user.id),
          );

      final log = ActivityLogItem(
        id: 'act-${DateTime.now().microsecondsSinceEpoch}',
        groupId: created.id,
        message: 'Created apartment group "${created.name}"',
        type: 'group',
        timestamp: DateTime.now(),
      );
      await _client.from('group_activity_logs').insert(_logToRow(log));

      return created;
    } catch (error) {
      throw Exception(_friendlyError(error));
    }
  }

  @override
  Future<Group> joinGroupByCode(String inviteCode) async {
    try {
      final result = await _client.rpc(
        'join_group_by_code',
        params: {'code': inviteCode.trim().toUpperCase()},
      );
      return _groupFromRow(Map<String, dynamic>.from(result as Map));
    } catch (error) {
      throw Exception(_friendlyError(error));
    }
  }

  @override
  Future<Roommate> addMemberByUsername({
    required String groupId,
    required String username,
  }) async {
    try {
      final result = await _client.rpc(
        'add_member_by_username',
        params: {
          'gid': groupId,
          'target_username': _cleanUsername(username),
        },
      );
      return _memberFromRow(Map<String, dynamic>.from(result as Map));
    } catch (error) {
      throw Exception(_friendlyError(error));
    }
  }

  // ---------------- Groups & Activity Logs ----------------

  @override
  Future<List<Group>> fetchGroups() async {
    if (_client.auth.currentSession == null) return const [];
    final rows = await _client
        .from('groups')
        .select()
        .order('created_at', ascending: true);
    return [
      for (final row in rows)
        _groupFromRow(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<void> syncGroups(List<Group> groups, Set<String> knownIds) async {
    if (_client.auth.currentSession == null) return;
    final currentIds = {for (final g in groups) g.id};
    final toDelete = knownIds.difference(currentIds).toList();
    if (toDelete.isNotEmpty) {
      await _client.from('groups').delete().inFilter('id', toDelete);
    }
    if (groups.isNotEmpty) {
      await _client.from('groups').upsert([
        for (final g in groups) _groupToRow(g),
      ]);
    }
  }

  @override
  Future<List<ActivityLogItem>> fetchActivityLogs() async {
    if (_client.auth.currentSession == null) return const [];
    final rows = await _client
        .from('group_activity_logs')
        .select()
        .order('timestamp', ascending: false);
    return [
      for (final row in rows)
        _logFromRow(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<void> syncActivityLogs(
    List<ActivityLogItem> logs,
    Set<String> knownIds,
  ) async {
    if (_client.auth.currentSession == null) return;
    final currentIds = {for (final l in logs) l.id};
    final toDelete = knownIds.difference(currentIds).toList();
    if (toDelete.isNotEmpty) {
      await _client
          .from('group_activity_logs')
          .delete()
          .inFilter('id', toDelete);
    }
    if (logs.isNotEmpty) {
      await _client.from('group_activity_logs').upsert([
        for (final l in logs) _logToRow(l),
      ]);
    }
  }

  // ---------------- Members ----------------

  @override
  Future<List<Roommate>> fetchMembers() async {
    if (_client.auth.currentSession == null) return const [];
    final rows = await _client.from('group_members').select();
    return [
      for (final row in rows)
        _memberFromRow(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<void> syncMembers(
    List<Roommate> members,
    Set<String> knownIds,
  ) async {
    if (_client.auth.currentSession == null) return;
    final currentIds = {for (final m in members) m.id};
    final toDelete = knownIds.difference(currentIds).toList();
    if (toDelete.isNotEmpty) {
      await _client.from('group_members').delete().inFilter('id', toDelete);
    }
    if (members.isNotEmpty) {
      await _client.from('group_members').upsert([
        for (final m in members) _memberToRow(m),
      ]);
    }
  }

  // ---------------- Expenses ----------------

  @override
  Future<List<Expense>> fetchExpenses() async {
    if (_client.auth.currentSession == null) return const [];
    final rows = await _client
        .from('expenses')
        .select()
        .order('created_at', ascending: false);
    return [
      for (final row in rows)
        _expenseFromRow(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<void> syncExpenses(
    List<Expense> expenses,
    Set<String> knownIds,
  ) async {
    if (_client.auth.currentSession == null) return;
    final currentIds = {for (final e in expenses) e.id};
    final toDelete = knownIds.difference(currentIds).toList();
    if (toDelete.isNotEmpty) {
      await _client.from('expenses').delete().inFilter('id', toDelete);
    }
    if (expenses.isNotEmpty) {
      await _client.from('expenses').upsert([
        for (final e in expenses) _expenseToRow(e),
      ]);
    }
  }

  // ---------------- Repayments ----------------

  @override
  Future<List<Repayment>> fetchRepayments() async {
    if (_client.auth.currentSession == null) return const [];
    final rows = await _client
        .from('repayments')
        .select()
        .order('created_at', ascending: false);
    return [
      for (final row in rows)
        _repaymentFromRow(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<void> syncRepayments(
    List<Repayment> repayments,
    Set<String> knownIds,
  ) async {
    if (_client.auth.currentSession == null) return;
    final currentIds = {for (final r in repayments) r.id};
    final toDelete = knownIds.difference(currentIds).toList();
    if (toDelete.isNotEmpty) {
      await _client.from('repayments').delete().inFilter('id', toDelete);
    }
    if (repayments.isNotEmpty) {
      await _client.from('repayments').upsert([
        for (final r in repayments) _repaymentToRow(r),
      ]);
    }
  }

  // ---------------- Realtime ----------------

  @override
  void Function()? subscribeChanges(void Function() onRemoteChange) {
    final channel = _client.channel('splitsplit_realtime');
    const tables = [
      'groups',
      'group_members',
      'group_activity_logs',
      'expenses',
      'repayments',
    ];
    for (final table in tables) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => onRemoteChange(),
      );
    }
    channel.subscribe();
    return () => unawaited(_client.removeChannel(channel));
  }

  // ---------------- Row mappers ----------------

  Map<String, dynamic> _groupToRow(Group g) => {
        'id': g.id,
        'owner_id': g.ownerId.isNotEmpty ? g.ownerId : _cachedUser?.id,
        'invite_code':
            g.inviteCode.isNotEmpty ? g.inviteCode : generateInviteCode(),
        'name': g.name,
        'flat_number': g.flatNumber,
        'description': g.description,
        'monthly_budget_uzs': g.monthlyBudgetUzs,
        'member_count': g.memberCount,
        'total_spent_uzs': g.totalSpentUzs,
        'is_archived': g.isArchived,
        'created_at': g.createdAt.toUtc().toIso8601String(),
      };

  Group _groupFromRow(Map<String, dynamic> row) => Group(
        id: row['id'] as String,
        ownerId: (row['owner_id'] as String?) ?? '',
        inviteCode: (row['invite_code'] as String?) ?? '',
        name: row['name'] as String,
        flatNumber: (row['flat_number'] as String?) ?? '',
        description: (row['description'] as String?) ?? '',
        monthlyBudgetUzs: (row['monthly_budget_uzs'] as num?)?.toInt() ?? 0,
        memberCount: (row['member_count'] as num?)?.toInt() ?? 1,
        totalSpentUzs: (row['total_spent_uzs'] as num?)?.toInt() ?? 0,
        isArchived: (row['is_archived'] as bool?) ?? false,
        createdAt: row['created_at'] != null
            ? DateTime.parse(row['created_at'] as String).toLocal()
            : DateTime.now(),
      );

  Map<String, dynamic> _logToRow(ActivityLogItem l) => {
        'id': l.id,
        'group_id': l.groupId,
        'message': l.message,
        'type': l.type,
        'timestamp': l.timestamp.toUtc().toIso8601String(),
      };

  ActivityLogItem _logFromRow(Map<String, dynamic> row) => ActivityLogItem(
        id: row['id'] as String,
        groupId: row['group_id'] as String,
        message: row['message'] as String,
        type: (row['type'] as String?) ?? 'group',
        timestamp: row['timestamp'] != null
            ? DateTime.parse(row['timestamp'] as String).toLocal()
            : DateTime.now(),
      );

  Map<String, dynamic> _memberToRow(Roommate m, {String? userId}) {
    final row = <String, dynamic>{
      'id': m.id,
      'group_id': m.groupId,
      'name': m.name,
      'telegram_username': m.telegramUsername,
      'room_note': m.roomNote,
      'phone_note': m.phoneNote,
    };
    if (userId != null) {
      row['user_id'] = userId;
    }
    return row;
  }

  Roommate _memberFromRow(Map<String, dynamic> row) => Roommate(
        id: row['id'] as String,
        groupId: row['group_id'] as String,
        name: row['name'] as String,
        telegramUsername: (row['telegram_username'] as String?) ?? '',
        roomNote: (row['room_note'] as String?) ?? '',
        phoneNote: (row['phone_note'] as String?) ?? '',
      );

  Map<String, dynamic> _expenseToRow(Expense e) => {
        'id': e.id,
        'group_id': e.groupId,
        'title': e.title,
        'amount_uzs': e.amountUzs,
        'category': e.category.name,
        'paid_by': e.paidBy,
        'shared_with': e.sharedWith,
        'created_at': e.createdAt.toUtc().toIso8601String(),
      };

  Expense _expenseFromRow(Map<String, dynamic> row) => Expense(
        id: row['id'] as String,
        groupId: row['group_id'] as String,
        title: row['title'] as String,
        amountUzs: (row['amount_uzs'] as num).toInt(),
        category: ExpenseCategory.values.byName(row['category'] as String),
        paidBy: row['paid_by'] as String,
        sharedWith: List<String>.from(row['shared_with'] as List),
        createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      );

  Map<String, dynamic> _repaymentToRow(Repayment r) => {
        'id': r.id,
        'group_id': r.groupId,
        'from_member_id': r.fromMemberId,
        'to_member_id': r.toMemberId,
        'amount_uzs': r.amountUzs,
        'method_note': r.methodNote,
        'created_at': r.createdAt.toUtc().toIso8601String(),
      };

  Repayment _repaymentFromRow(Map<String, dynamic> row) => Repayment(
        id: row['id'] as String,
        groupId: row['group_id'] as String,
        fromMemberId: row['from_member_id'] as String,
        toMemberId: row['to_member_id'] as String,
        amountUzs: (row['amount_uzs'] as num).toInt(),
        methodNote: (row['method_note'] as String?) ?? '',
        createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      );
}
