import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:split_split/data/currency_api_service.dart';
import 'package:split_split/data/member_storage_service.dart';
import 'package:split_split/models/roommate.dart';
import 'package:split_split/state/member_api_provider.dart';
import 'package:split_split/ui/screens/add_member_screen.dart';
import 'package:split_split/ui/screens/member_profile_screen.dart';
import 'package:split_split/ui/screens/members_list_screen.dart';
import 'package:split_split/ui/widgets/async_state_view.dart';

/// Member 4 (Dilnavoz Sultonova): 2 unit tests + 1 widget test.
void main() {
  group('Member 4 - REST API and roommates', () {
    // Test 10 (unit): CBU JSON -> CurrencyRate list.
    test('parses CBU currency JSON into CurrencyRate list', () {
      // Same shape as https://cbu.uz/uz/arkhiv-kursov-valyut/json/
      // (numbers arrive as strings, extra currencies must be ignored).
      const cbuJson = '''
      [
        {"Ccy": "KZT", "CcyNm_EN": "Kazakhstan Tenge", "Nominal": "1",
         "Rate": "25.90", "Diff": "0.04", "Date": "13.12.2026"},
        {"Ccy": "GBP", "CcyNm_EN": "Pound Sterling", "Nominal": "1",
         "Rate": "16000.00", "Diff": "0", "Date": "13.12.2026"},
        {"Ccy": "USD", "CcyNm_EN": "US Dollar", "Nominal": "1",
         "Rate": "12185.77", "Diff": "13.65", "Date": "13.12.2026"},
        {"Ccy": "EUR", "CcyNm_EN": "Euro", "Nominal": "1",
         "Rate": "13141.13", "Diff": "-32.76", "Date": "13.12.2026"},
        {"Ccy": "RUB", "CcyNm_EN": "Russian Ruble", "Nominal": "1",
         "Rate": "147.22", "Diff": "0.14", "Date": "13.12.2026"}
      ]
      ''';

      final rates = CurrencyApiService.parseCbuRates(jsonDecode(cbuJson));

      // Only the 4 tracked currencies, always in the same order.
      expect(rates.map((r) => r.code), ['USD', 'EUR', 'RUB', 'KZT']);

      final usd = rates.first;
      expect(usd.name, 'US Dollar');
      expect(usd.nominal, 1);
      expect(usd.rateUzs, 12185.77);
      expect(usd.diffUzs, 13.65);
      expect(usd.date, '13.12.2026');
      expect(rates[1].diffUzs, -32.76);
    });

    // Test 11 (unit): USD -> UZS conversion.
    test('converts USD to UZS using the live rate', () {
      const usd = CurrencyRate(code: 'USD', name: 'US Dollar', rateUzs: 12185.77);

      // 400 USD monthly rent -> 4,874,308 UZS (rounded to whole soums).
      expect(convertToUzs(400, usd), 4874308);
      expect(convertToUzs(1, usd), 12186);

      // The reverse direction gives the original amount back.
      expect(convertFromUzs(1218577, usd), closeTo(100, 0.001));

      // A rate quoted per 10 units is converted per single unit.
      const tenUnits = CurrencyRate(
        code: 'XYZ',
        name: 'Test currency',
        nominal: 10,
        rateUzs: 250,
      );
      expect(convertToUzs(4, tenUnits), 100);
    });

    // Test 12 (widget): AsyncStateView Error state + Retry button.
    testWidgets('AsyncStateView renders Error text and Retry calls back',
        (WidgetTester tester) async {
      var retryCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AsyncStateView<List<CurrencyRate>>(
              value: AsyncValue.error(
                const CurrencyApiException(
                  'No internet connection. Please try again.',
                ),
                StackTrace.empty,
              ),
              onRetry: () => retryCount++,
              dataBuilder: (rates) => Text('${rates.length} rates'),
            ),
          ),
        ),
      );

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(
        find.text('No internet connection. Please try again.'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(retryCount, 1);
    });
  });

  group('Member 4 - roommate management extras', () {
    test('search filters roommates by name, @username or room', () {
      const roommates = [
        Roommate(id: '1', groupId: 'g', name: 'Komil', telegramUsername: 'komil_q', roomNote: 'Room A'),
        Roommate(id: '2', groupId: 'g', name: 'Nurlan', telegramUsername: 'nurlan_m', roomNote: 'Room C'),
      ];

      expect(filterRoommates(roommates, '').length, 2);
      expect(filterRoommates(roommates, 'KOM').single.name, 'Komil');
      expect(filterRoommates(roommates, '@nurlan').single.name, 'Nurlan');
      expect(filterRoommates(roommates, 'room c').single.name, 'Nurlan');
      expect(filterRoommates(roommates, 'zzz'), isEmpty);
    });

    testWidgets('AddMemberScreen rejects a name that already exists',
        (WidgetTester tester) async {
      Roommate? added;
      await tester.pumpWidget(
        MaterialApp(
          home: AddMemberScreen(
            groupId: 'g',
            existingNames: const ['Komil', 'Nurlan'],
            onMemberAdded: (roommate) => added = roommate,
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField).first, '  komil ');
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      expect(find.text('A roommate with this name already exists'), findsOneWidget);
      expect(added, isNull);
    });

    test('roommates added with MemberNotifier survive an app restart', () async {
      SharedPreferences.setMockInitialValues({});

      final firstRun = ProviderContainer();
      firstRun.read(memberProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      firstRun.read(memberProvider.notifier).addMember(
            const Roommate(id: 'member-5', groupId: 'chilonzor-flat-42', name: 'Aziz'),
          );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      firstRun.dispose();

      // A new container works like a fresh app start: it loads saved data.
      final secondRun = ProviderContainer();
      addTearDown(secondRun.dispose);
      secondRun.read(memberProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final names = secondRun.read(memberProvider).map((r) => r.name);
      expect(names, contains('Aziz'));
      expect(names.length, 5);
    });
  });

  group('Member 4 - safe saving and removing', () {
    test('a change made while roommates load keeps the loaded roommates',
        () async {
      final storage = _SlowStorage();
      final container = ProviderContainer(
        overrides: [memberStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      container.read(memberProvider);

      // Rename Ali before the saved list has arrived.
      container.read(memberProvider.notifier).updateMember(
            const Roommate(id: 'r-1', groupId: 'g', name: 'Ali K'),
          );
      expect(storage.savedLists, isEmpty);

      storage.finishLoading();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // The rename was applied to the loaded list, nobody was dropped.
      expect(storage.savedLists.single.map((r) => r.name), ['Ali K', 'Bek']);
      expect(container.read(memberProvider).map((r) => r.name), ['Ali K', 'Bek']);
    });

    test('a refresh keeps showing the current roommates until reloaded',
        () async {
      final storage = _SlowStorage();
      final container = ProviderContainer(
        overrides: [memberStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      container.read(memberProvider);
      storage.finishLoading();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // Like a refresh after a change on the server.
      container.invalidate(memberProvider);
      expect(container.read(memberProvider).map((r) => r.name), ['Ali', 'Bek']);
    });

    test('roommate count text uses the right word', () {
      expect(roommateCountText(1), '1 roommate');
      expect(roommateCountText(4), '4 roommates');
    });

    test('nothing is saved when the saved roommates cannot be loaded',
        () async {
      final storage = _SlowStorage(failLoading: true);
      final container = ProviderContainer(
        overrides: [memberStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      container.read(memberProvider);
      storage.finishLoading();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      container.read(memberProvider.notifier).addMember(
            const Roommate(id: 'r-3', groupId: 'g', name: 'Sara'),
          );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(storage.savedLists, isEmpty);
    });

    testWidgets('a roommate with unpaid debts cannot be removed',
        (WidgetTester tester) async {
      // Tall screen, so every button of the profile is built.
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      String? removedId;
      await tester.pumpWidget(
        MaterialApp(
          home: MemberProfileScreen(
            groupId: 'g',
            memberId: 'member-4',
            roommate: const Roommate(id: 'member-4', groupId: 'g', name: 'Dilnavoz'),
            openDebtCount: 2,
            onRemoveMember: (id) => removedId = id,
          ),
        ),
      );

      await tester.tap(find.text('Remove from Group'));
      await tester.pumpAndSettle();

      expect(find.text('Settle Up First'), findsOneWidget);
      expect(find.textContaining('2 unpaid debts'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(removedId, isNull);

      // Without permission to remove (not the owner), the button is hidden.
      await tester.pumpWidget(
        const MaterialApp(
          home: MemberProfileScreen(
            groupId: 'g',
            memberId: 'member-4',
            roommate: Roommate(id: 'member-4', groupId: 'g', name: 'Dilnavoz'),
          ),
        ),
      );
      expect(find.text('Remove from Group'), findsNothing);
    });
  });
}

/// Storage whose loading finishes only when the test says so.
class _SlowStorage extends MemberStorageService {
  _SlowStorage({this.failLoading = false});

  final bool failLoading;
  final _loading = Completer<void>();
  final List<List<Roommate>> savedLists = [];

  void finishLoading() => _loading.complete();

  @override
  Future<List<Roommate>?> loadMembers() async {
    await _loading.future;
    if (failLoading) throw const FormatException('Saved roommates are damaged');
    return const [
      Roommate(id: 'r-1', groupId: 'g', name: 'Ali'),
      Roommate(id: 'r-2', groupId: 'g', name: 'Bek'),
    ];
  }

  @override
  Future<void> saveMembers(List<Roommate> roommates) async {
    savedLists.add(roommates);
  }
}
