import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/group_storage_service.dart';
import '../models/group.dart';

/// Immutable state holding apartment groups, activity log entries,
/// and the active search filter query.
class GroupState {
  final List<Group> groups;
  final List<ActivityLogItem> activityLogs;
  final String searchQuery;

  GroupState({
    List<Group> groups = const [],
    List<ActivityLogItem> activityLogs = const [],
    this.searchQuery = '',
  })  : groups = List.unmodifiable(groups),
        activityLogs = List.unmodifiable(activityLogs);

  /// Active (non-archived) apartment groups.
  List<Group> get activeGroups =>
      groups.where((g) => !g.isArchived).toList();

  /// Archived apartment groups.
  List<Group> get archivedGroups =>
      groups.where((g) => g.isArchived).toList();

  /// Active apartment groups filtered by [searchQuery] across name,
  /// flat number, and description.
  List<Group> get filteredActiveGroups {
    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return activeGroups;
    }
    return activeGroups.where((g) {
      return g.name.toLowerCase().contains(query) ||
          g.flatNumber.toLowerCase().contains(query) ||
          g.description.toLowerCase().contains(query);
    }).toList();
  }

  /// Finds a group by [groupId], or returns null if none matches.
  Group? findGroupById(String groupId) {
    for (final group in groups) {
      if (group.id == groupId) {
        return group;
      }
    }
    return null;
  }

  /// Returns chronological activity entries for [groupId], newest first.
  List<ActivityLogItem> activityForGroup(String groupId) {
    final items = activityLogs
        .where((item) => item.groupId == groupId)
        .toList();
    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items;
  }

  GroupState copyWith({
    List<Group>? groups,
    List<ActivityLogItem>? activityLogs,
    String? searchQuery,
  }) {
    return GroupState(
      groups: groups ?? this.groups,
      activityLogs: activityLogs ?? this.activityLogs,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

/// Provides the [GroupStorageService] used by [GroupNotifier].
final groupStorageProvider = Provider<GroupStorageService>(
  (ref) => GroupStorageService(),
);

/// Manages apartment group CRUD, archiving/restoring, search filtering,
/// local persistence, and group activity logs.
class GroupNotifier extends Notifier<GroupState> {
  int _idCounter = 0;
  bool _changedBeforeLoad = false;

  String _nextId(String prefix) {
    _idCounter += 1;
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-$_idCounter';
  }

  GroupState _buildInitialDemoState() {
    const demoGroupId = 'chilonzor-flat-42';
    return GroupState(
      groups: [
        Group(
          id: demoGroupId,
          name: 'Chilonzor Student Flat #42',
          flatNumber: 'Flat 42',
          description: 'Shared 4-roommate apartment near Chilonzor metro',
          monthlyBudgetUzs: 4000000,
          memberCount: 4,
          totalSpentUzs: 320000,
          createdAt: DateTime(2026, 11, 1),
        ),
      ],
      activityLogs: [
        ActivityLogItem(
          id: 'act-4',
          groupId: demoGroupId,
          message: 'Expense added: Weekly Bazaar Groceries (200,000 UZS)',
          type: 'expense',
          timestamp: DateTime(2026, 11, 20, 18, 30),
        ),
        ActivityLogItem(
          id: 'act-3',
          groupId: demoGroupId,
          message: 'Expense added: Uztelecom Fiber Internet (120,000 UZS)',
          type: 'expense',
          timestamp: DateTime(2026, 11, 18, 12, 15),
        ),
        ActivityLogItem(
          id: 'act-2',
          groupId: demoGroupId,
          message: '4 roommates joined Chilonzor Student Flat #42',
          type: 'member',
          timestamp: DateTime(2026, 11, 2, 10, 0),
        ),
        ActivityLogItem(
          id: 'act-1',
          groupId: demoGroupId,
          message: 'Created apartment group "Chilonzor Student Flat #42"',
          type: 'group',
          timestamp: DateTime(2026, 11, 1, 9, 0),
        ),
      ],
    );
  }

  @override
  GroupState build() {
    _changedBeforeLoad = false;
    final storage = ref.read(groupStorageProvider);
    _loadSaved();
    return storage.seedDemoOnStartup ? _buildInitialDemoState() : GroupState();
  }

  Future<void> _loadSaved() async {
    final storage = ref.read(groupStorageProvider);
    try {
      final savedGroups = await storage.loadGroups();
      final savedLogs = await storage.loadActivityLogs();
      if (!ref.mounted || _changedBeforeLoad) return;

      if (savedGroups == null) {
        // First launch: persist the seeded demo flat immediately.
        await storage.saveGroups(state.groups);
        await storage.saveActivityLogs(state.activityLogs);
      } else {
        state = state.copyWith(
          groups: savedGroups,
          activityLogs: savedLogs ?? const [],
        );
      }
    } catch (error) {
      debugPrint('Could not load apartment groups: $error');
    }
  }

  /// Reloads saved groups and activity logs from device storage.
  Future<void> reloadFromStorage() async {
    _changedBeforeLoad = false;
    await _loadSaved();
  }

  void _updateAndPersist(
    GroupState next, {
    bool saveGroups = true,
    bool saveLogs = true,
  }) {
    _changedBeforeLoad = true;
    state = next;
    _persist(next, saveGroups: saveGroups, saveLogs: saveLogs);
  }

  Future<void> _persist(
    GroupState snapshot, {
    bool saveGroups = true,
    bool saveLogs = true,
  }) async {
    try {
      final storage = ref.read(groupStorageProvider);
      if (saveGroups) {
        await storage.saveGroups(snapshot.groups);
      }
      if (saveLogs) {
        await storage.saveActivityLogs(snapshot.activityLogs);
      }
    } catch (error) {
      debugPrint('Could not save apartment groups: $error');
    }
  }

  /// Adds an existing [Group] instance and records a creation activity entry.
  void addGroup(Group group) {
    final entry = ActivityLogItem(
      id: _nextId('act'),
      groupId: group.id,
      message: 'Created apartment group "${group.name}"',
      type: 'group',
      timestamp: DateTime.now(),
    );
    _updateAndPersist(
      state.copyWith(
        groups: [...state.groups, group],
        activityLogs: [entry, ...state.activityLogs],
      ),
    );
  }

  /// Creates and registers a new apartment group from form fields.
  Group createGroup({
    required String name,
    required String flatNumber,
    required int monthlyBudgetUzs,
    String description = '',
  }) {
    final newGroup = Group(
      id: _nextId('group'),
      name: name.trim(),
      flatNumber: flatNumber.trim(),
      description: description.trim(),
      monthlyBudgetUzs: monthlyBudgetUzs,
      memberCount: 1,
      totalSpentUzs: 0,
      isArchived: false,
      createdAt: DateTime.now(),
    );
    addGroup(newGroup);
    return newGroup;
  }

  /// Updates an existing group and logs whether it was edited, archived,
  /// or restored.
  void updateGroup(Group updatedGroup) {
    final existing = state.groups;
    final index = existing.indexWhere((g) => g.id == updatedGroup.id);

    String logMessage = 'Updated group "${updatedGroup.name}"';
    List<Group> nextGroups;

    if (index == -1) {
      nextGroups = [...existing, updatedGroup];
      logMessage = 'Created apartment group "${updatedGroup.name}"';
    } else {
      final previous = existing[index];
      nextGroups = [...existing];
      nextGroups[index] = updatedGroup;
      if (!previous.isArchived && updatedGroup.isArchived) {
        logMessage = 'Archived apartment group "${updatedGroup.name}"';
      } else if (previous.isArchived && !updatedGroup.isArchived) {
        logMessage = 'Restored apartment group "${updatedGroup.name}"';
      }
    }

    final entry = ActivityLogItem(
      id: _nextId('act'),
      groupId: updatedGroup.id,
      message: logMessage,
      type: 'group',
      timestamp: DateTime.now(),
    );

    _updateAndPersist(
      state.copyWith(
        groups: nextGroups,
        activityLogs: [entry, ...state.activityLogs],
      ),
    );
  }

  /// Moves [groupId] to the archive and records an audit entry.
  void archiveGroup(String groupId) {
    final group = state.findGroupById(groupId);
    if (group == null || group.isArchived) return;

    final updated = group.copyWith(isArchived: true);
    final nextGroups = [
      for (final g in state.groups) g.id == groupId ? updated : g,
    ];
    final entry = ActivityLogItem(
      id: _nextId('act'),
      groupId: groupId,
      message: 'Archived apartment group "${group.name}"',
      type: 'group',
      timestamp: DateTime.now(),
    );
    _updateAndPersist(
      state.copyWith(
        groups: nextGroups,
        activityLogs: [entry, ...state.activityLogs],
      ),
    );
  }

  /// Restores an archived [groupId] back to active groups.
  void restoreGroup(String groupId) {
    final group = state.findGroupById(groupId);
    if (group == null || !group.isArchived) return;

    final updated = group.copyWith(isArchived: false);
    final nextGroups = [
      for (final g in state.groups) g.id == groupId ? updated : g,
    ];
    final entry = ActivityLogItem(
      id: _nextId('act'),
      groupId: groupId,
      message: 'Restored apartment group "${group.name}"',
      type: 'group',
      timestamp: DateTime.now(),
    );
    _updateAndPersist(
      state.copyWith(
        groups: nextGroups,
        activityLogs: [entry, ...state.activityLogs],
      ),
    );
  }

  /// Permanently removes [groupId] and its activity log entries.
  void deleteGroup(String groupId) {
    _updateAndPersist(
      state.copyWith(
        groups: state.groups.where((g) => g.id != groupId).toList(),
        activityLogs:
            state.activityLogs.where((item) => item.groupId != groupId).toList(),
      ),
    );
  }

  /// Updates the active group search filter string.
  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  /// Appends a chronological activity entry for [groupId].
  void logActivity({
    required String groupId,
    required String message,
    String type = 'group',
    DateTime? timestamp,
  }) {
    final entry = ActivityLogItem(
      id: _nextId('act'),
      groupId: groupId,
      message: message,
      type: type,
      timestamp: timestamp ?? DateTime.now(),
    );
    _updateAndPersist(
      state.copyWith(
        activityLogs: [entry, ...state.activityLogs],
      ),
      saveGroups: false,
    );
  }

  /// Synchronizes derived [totalSpentUzs] or [memberCount] on [groupId]
  /// without emitting noisy activity entries.
  void updateGroupTotals({
    required String groupId,
    int? totalSpentUzs,
    int? memberCount,
  }) {
    final index = state.groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;

    final current = state.groups[index];
    final updated = current.copyWith(
      totalSpentUzs: totalSpentUzs ?? current.totalSpentUzs,
      memberCount: memberCount ?? current.memberCount,
    );
    final nextGroups = [...state.groups];
    nextGroups[index] = updated;
    _updateAndPersist(
      state.copyWith(groups: nextGroups),
      saveLogs: false,
    );
  }

  /// Replaces all groups and optionally activity logs in state.
  void replaceAll({
    required List<Group> groups,
    List<ActivityLogItem>? activityLogs,
  }) {
    _updateAndPersist(
      state.copyWith(
        groups: groups,
        activityLogs: activityLogs ?? state.activityLogs,
      ),
      saveLogs: activityLogs != null,
    );
  }
}

/// Riverpod provider exposing [GroupNotifier] and [GroupState].
final groupProvider = NotifierProvider<GroupNotifier, GroupState>(
  GroupNotifier.new,
);
