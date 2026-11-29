
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_split/models/roommate.dart';
import 'package:split_split/ui/screens/members_list_screen.dart';

void main() {
  group('MembersListScreen Tests', () {
    testWidgets('Displays empty state when there are no roommates',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MembersListScreen(
            groupId: 'group-1',
          ),
        ),
      );

      expect(find.text('No Roommates Yet'), findsOneWidget);
      expect(find.text('Add First Member'), findsOneWidget);
    });

    testWidgets('Displays roommate information',
        (WidgetTester tester) async {
      final roommate = Roommate(
        id: '1',
        groupId: 'group-1',
        name: 'Dilnavoz',
        telegramUsername: 'dilnavoz',
        roomNote: 'Room 101',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MembersListScreen(
            groupId: 'group-1',
            roommates: [roommate],
          ),
        ),
      );

      expect(find.text('Dilnavoz'), findsOneWidget);
      expect(find.text('@dilnavoz'), findsOneWidget);
      expect(find.text('Room 101'), findsOneWidget);
    });
  });
}
