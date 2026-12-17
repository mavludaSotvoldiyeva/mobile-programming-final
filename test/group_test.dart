import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:split_split/data/group_storage_service.dart';
import 'package:split_split/models/group.dart';
import 'package:split_split/state/group_provider.dart';
import 'package:split_split/ui/screens/create_group_screen.dart';

class _InMemoryGroupStorage extends GroupStorageService {
  List<Group>? savedGroups;
  List<ActivityLogItem>? savedLogs;

  @override
  Future<List<Group>?> loadGroups() async => savedGroups;

  @override
  Future<void> saveGroups(List<Group> groups) async {
    savedGroups = List<Group>.from(groups);
  }

  @override
  Future<List<ActivityLogItem>?> loadActivityLogs() async => savedLogs;

  @override
  Future<void> saveActivityLogs(List<ActivityLogItem> items) async {
    savedLogs = List<ActivityLogItem>.from(items);
  }

  @override
  Future<void> clear() async {
    savedGroups = null;
    savedLogs = null;
  }
}

void main() {
  test(
    'GroupNotifier creating, archiving, restoring, searching, and deleting updates state',
    () {
      final fakeStorage = _InMemoryGroupStorage();
      final container = ProviderContainer(
        overrides: [groupStorageProvider.overrideWithValue(fakeStorage)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(groupProvider.notifier);

      final created = notifier.createGroup(
        name: 'Yunusobod Student Flat #12',
        flatNumber: 'Flat 12',
        monthlyBudgetUzs: 3500000,
        description: 'Spring semester',
      );

      var state = container.read(groupProvider);
      expect(state.activeGroups.any((g) => g.id == created.id), isTrue);
      expect(state.findGroupById(created.id)?.name, 'Yunusobod Student Flat #12');
      expect(state.activityForGroup(created.id).length, 1);
      expect(fakeStorage.savedGroups?.any((g) => g.id == created.id), isTrue);

      notifier.setSearchQuery('Yunusobod');
      state = container.read(groupProvider);
      expect(state.filteredActiveGroups.map((g) => g.id), [created.id]);

      notifier.setSearchQuery('');
      notifier.archiveGroup(created.id);
      state = container.read(groupProvider);
      expect(state.findGroupById(created.id)?.isArchived, isTrue);
      expect(state.activeGroups.any((g) => g.id == created.id), isFalse);
      expect(state.archivedGroups.any((g) => g.id == created.id), isTrue);
      expect(state.activityForGroup(created.id).length, 2);

      notifier.restoreGroup(created.id);
      state = container.read(groupProvider);
      expect(state.findGroupById(created.id)?.isArchived, isFalse);
      expect(state.activeGroups.any((g) => g.id == created.id), isTrue);

      notifier.deleteGroup(created.id);
      state = container.read(groupProvider);
      expect(state.findGroupById(created.id), isNull);
      expect(state.activityForGroup(created.id), isEmpty);
    },
  );

  test(
    'Group and ActivityLogItem JSON round-trip and GroupStorageService persistence',
    () async {
      SharedPreferences.setMockInitialValues({});
      final storage = GroupStorageService();

      expect(await storage.loadGroups(), isNull);
      expect(await storage.loadActivityLogs(), isNull);

      final group = Group(
        id: 'group-roundtrip-1',
        name: 'Chilonzor Flat #42',
        flatNumber: 'Flat 42',
        description: '4 roommates near metro',
        monthlyBudgetUzs: 4000000,
        memberCount: 4,
        totalSpentUzs: 320000,
        isArchived: true,
        createdAt: DateTime.utc(2026, 11, 15, 10, 30),
      );
      final activity = ActivityLogItem(
        id: 'act-roundtrip-1',
        groupId: group.id,
        message: 'Expense added: Groceries 200,000 UZS',
        type: 'expense',
        timestamp: DateTime.utc(2026, 11, 20, 18, 0),
      );

      final decodedGroup = Group.fromJson(
        jsonDecode(jsonEncode(group.toJson())) as Map<String, dynamic>,
      );
      expect(decodedGroup.id, group.id);
      expect(decodedGroup.name, group.name);
      expect(decodedGroup.flatNumber, group.flatNumber);
      expect(decodedGroup.description, group.description);
      expect(decodedGroup.monthlyBudgetUzs, group.monthlyBudgetUzs);
      expect(decodedGroup.memberCount, group.memberCount);
      expect(decodedGroup.totalSpentUzs, group.totalSpentUzs);
      expect(decodedGroup.isArchived, group.isArchived);
      expect(decodedGroup.createdAt, group.createdAt);

      final decodedActivity = ActivityLogItem.fromJson(
        jsonDecode(jsonEncode(activity.toJson())) as Map<String, dynamic>,
      );
      expect(decodedActivity.id, activity.id);
      expect(decodedActivity.groupId, activity.groupId);
      expect(decodedActivity.message, activity.message);
      expect(decodedActivity.type, activity.type);
      expect(decodedActivity.timestamp, activity.timestamp);

      await storage.saveGroups([group]);
      await storage.saveActivityLogs([activity]);

      final loadedGroups = await storage.loadGroups();
      final loadedLogs = await storage.loadActivityLogs();
      expect(loadedGroups?.length, 1);
      expect(loadedGroups?.first.toJson(), group.toJson());
      expect(loadedLogs?.length, 1);
      expect(loadedLogs?.first.toJson(), activity.toJson());

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(GroupStorageService.groupsKey, '{broken-json');
      await expectLater(storage.loadGroups(), throwsFormatException);
    },
  );

  testWidgets(
    'CreateGroupScreen shows error when group name is empty and submits valid group',
    (WidgetTester tester) async {
      Group? createdGroup;

      await tester.pumpWidget(
        MaterialApp(
          home: CreateGroupScreen(
            onGroupCreated: (group) => createdGroup = group,
          ),
        ),
      );

      await tester.tap(find.text('Create Group'));
      await tester.pump();

      expect(find.text('Apartment group name is required'), findsOneWidget);
      expect(createdGroup, isNull);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Mirzo Ulugbek Flat #7');
      await tester.enterText(fields.at(1), 'Flat 7');
      await tester.enterText(fields.at(2), '4500000');
      await tester.enterText(fields.at(3), 'Near metro');

      await tester.tap(find.text('Create Group'));
      await tester.pump();

      expect(find.text('Apartment group name is required'), findsNothing);
      expect(createdGroup, isNotNull);
      expect(createdGroup!.name, 'Mirzo Ulugbek Flat #7');
      expect(createdGroup!.flatNumber, 'Flat 7');
      expect(createdGroup!.monthlyBudgetUzs, 4500000);
      expect(createdGroup!.description, 'Near metro');
    },
  );
}
