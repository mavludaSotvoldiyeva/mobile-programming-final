import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/group.dart';

/// Persists apartment groups and group activity log entries locally as JSON
/// lists in `shared_preferences` so user data survives app restarts.
class GroupStorageService {
  static const String groupsKey = 'splitsplit_groups_v1';
  static const String activityLogsKey = 'splitsplit_group_activity_v1';

  /// Whether [GroupNotifier] should display seeded demo data before storage
  /// finishes loading. Remote backends override this to `false`.
  bool get seedDemoOnStartup => true;

  Future<List<T>?> _loadJsonList<T>({
    required String key,
    required String label,
    required T Function(Map<String, dynamic> json) fromJson,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw FormatException('Saved $label are not a list.');
      }
      return [
        for (final item in decoded) fromJson(item as Map<String, dynamic>),
      ];
    } on FormatException {
      rethrow;
    } catch (error) {
      throw FormatException('Saved $label are damaged: $error');
    }
  }

  /// Returns saved apartment groups, or `null` when nothing has been saved yet
  /// (first launch). Throws [FormatException] if the stored JSON is invalid.
  Future<List<Group>?> loadGroups() {
    return _loadJsonList(
      key: groupsKey,
      label: 'apartment groups',
      fromJson: Group.fromJson,
    );
  }

  /// Replaces the stored apartment groups list with [groups].
  Future<void> saveGroups(List<Group> groups) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode([
      for (final group in groups) group.toJson(),
    ]);
    final saved = await prefs.setString(groupsKey, raw);
    if (!saved) {
      throw StateError('Could not save apartment groups on this device.');
    }
  }

  /// Returns saved activity log entries, or `null` when nothing has been saved
  /// yet. Throws [FormatException] if the stored JSON is invalid.
  Future<List<ActivityLogItem>?> loadActivityLogs() {
    return _loadJsonList(
      key: activityLogsKey,
      label: 'group activity logs',
      fromJson: ActivityLogItem.fromJson,
    );
  }

  /// Replaces the stored activity log list with [items].
  Future<void> saveActivityLogs(List<ActivityLogItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode([
      for (final item in items) item.toJson(),
    ]);
    final saved = await prefs.setString(activityLogsKey, raw);
    if (!saved) {
      throw StateError('Could not save group activity logs on this device.');
    }
  }

  /// Clears stored apartment groups and activity logs from `shared_preferences`.
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(groupsKey);
    await prefs.remove(activityLogsKey);
  }
}
