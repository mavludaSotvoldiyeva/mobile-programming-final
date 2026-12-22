import '../../models/expense.dart';
import '../../models/group.dart';
import '../../models/repayment.dart';
import '../../models/roommate.dart';
import '../expense_storage_service.dart';
import '../group_storage_service.dart';
import '../member_storage_service.dart';
import '../repayment_storage_service.dart';
import 'backend_client.dart';

/// Shared diff-based adapter for [GroupStorageService] backed by [BackendClient].
class SupabaseGroupStorage extends GroupStorageService {
  final BackendClient backend;
  final Set<String> knownGroupIds = {};
  final Set<String> knownLogIds = {};

  SupabaseGroupStorage(this.backend);

  @override
  bool get seedDemoOnStartup => false;

  @override
  Future<List<Group>?> loadGroups() async {
    if (backend.currentUser == null) return const [];
    final groups = await backend.fetchGroups();
    knownGroupIds
      ..clear()
      ..addAll(groups.map((g) => g.id));
    return groups;
  }

  @override
  Future<void> saveGroups(List<Group> groups) async {
    if (backend.currentUser == null) return;
    await backend.syncGroups(groups, knownGroupIds);
    knownGroupIds
      ..clear()
      ..addAll(groups.map((g) => g.id));
  }

  @override
  Future<List<ActivityLogItem>?> loadActivityLogs() async {
    if (backend.currentUser == null) return const [];
    final logs = await backend.fetchActivityLogs();
    knownLogIds
      ..clear()
      ..addAll(logs.map((l) => l.id));
    return logs;
  }

  @override
  Future<void> saveActivityLogs(List<ActivityLogItem> items) async {
    if (backend.currentUser == null) return;
    await backend.syncActivityLogs(items, knownLogIds);
    knownLogIds
      ..clear()
      ..addAll(items.map((l) => l.id));
  }

  @override
  Future<void> clear() async {
    knownGroupIds.clear();
    knownLogIds.clear();
  }
}

/// Diff-based adapter for [MemberStorageService] backed by [BackendClient].
class SupabaseMemberStorage extends MemberStorageService {
  final BackendClient backend;
  final Set<String> knownGroupIds;
  final Set<String> _knownIds = {};

  SupabaseMemberStorage(this.backend, {required this.knownGroupIds});

  @override
  Future<List<Roommate>?> loadMembers() async {
    if (backend.currentUser == null) return const [];
    final members = await backend.fetchMembers();
    _knownIds
      ..clear()
      ..addAll(members.map((m) => m.id));
    return members;
  }

  @override
  Future<void> saveMembers(List<Roommate> roommates) async {
    if (backend.currentUser == null) return;
    // Never push local demo roommates for groups the user does not belong to.
    final filtered = [
      for (final m in roommates)
        if (m.groupId != 'chilonzor-flat-42' || knownGroupIds.contains(m.groupId))
          m,
    ];
    await backend.syncMembers(filtered, _knownIds);
    _knownIds
      ..clear()
      ..addAll(filtered.map((m) => m.id));
  }
}

/// Diff-based adapter for [ExpenseStorageService] backed by [BackendClient].
class SupabaseExpenseStorage extends ExpenseStorageService {
  final BackendClient backend;
  final Set<String> knownGroupIds;
  final Set<String> _knownIds = {};

  SupabaseExpenseStorage(this.backend, {required this.knownGroupIds});

  @override
  Future<List<Expense>> loadExpenses() async {
    if (backend.currentUser == null) return const [];
    final expenses = await backend.fetchExpenses();
    _knownIds
      ..clear()
      ..addAll(expenses.map((e) => e.id));
    return expenses;
  }

  @override
  Future<void> saveExpenses(List<Expense> expenses) async {
    if (backend.currentUser == null) return;
    // Never push hardcoded demo expenses when the user has no matching group.
    final filtered = [
      for (final e in expenses)
        if (e.groupId != 'chilonzor-flat-42' || knownGroupIds.contains(e.groupId))
          e,
    ];
    await backend.syncExpenses(filtered, _knownIds);
    _knownIds
      ..clear()
      ..addAll(filtered.map((e) => e.id));
  }
}

/// Diff-based adapter for [RepaymentStorageService] backed by [BackendClient].
class SupabaseRepaymentStorage extends RepaymentStorageService {
  final BackendClient backend;
  final Set<String> _knownIds = {};

  SupabaseRepaymentStorage(this.backend);

  @override
  Future<List<Repayment>> loadRepayments() async {
    if (backend.currentUser == null) return const [];
    final repayments = await backend.fetchRepayments();
    _knownIds
      ..clear()
      ..addAll(repayments.map((r) => r.id));
    return repayments;
  }

  @override
  Future<void> saveRepayments(List<Repayment> repayments) async {
    if (backend.currentUser == null) return;
    await backend.syncRepayments(repayments, _knownIds);
    _knownIds
      ..clear()
      ..addAll(repayments.map((r) => r.id));
  }
}
