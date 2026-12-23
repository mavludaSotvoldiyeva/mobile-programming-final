import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/currency_api_service.dart';
import '../data/member_storage_service.dart';
import '../models/expense.dart';
import '../models/roommate.dart';

// ---------------- Roommates (Screens 22-25) ----------------

/// The 4 demo roommates of "Chilonzor Student Flat #42", used on first launch.
const List<Roommate> demoRoommates = [
  Roommate(
    id: 'member-1',
    groupId: 'chilonzor-flat-42',
    name: 'Komil',
    telegramUsername: 'komil_q',
    roomNote: 'Room A',
  ),
  Roommate(
    id: 'member-2',
    groupId: 'chilonzor-flat-42',
    name: 'Mavluda',
    telegramUsername: 'mavluda_s',
    roomNote: 'Room B',
  ),
  Roommate(
    id: 'member-3',
    groupId: 'chilonzor-flat-42',
    name: 'Nurlan',
    telegramUsername: 'nurlan_m',
    roomNote: 'Room C',
  ),
  Roommate(
    id: 'member-4',
    groupId: 'chilonzor-flat-42',
    name: 'Dilnavoz',
    telegramUsername: 'dilnavoz_s',
    roomNote: 'Room D',
  ),
];

/// Storage used by [MemberNotifier]. Tests override it with a fake.
final memberStorageProvider = Provider<MemberStorageService>(
  (ref) => MemberStorageService(),
);

/// Holds every roommate of every group and saves each change.
/// Flow: start with demo roommates -> load the saved list -> after every
/// add / edit / remove, save the whole list again.
/// A change made while the list is still loading waits for the load and is
/// then applied to the loaded list, so saving can never replace roommates
/// that were not loaded yet. When loading fails, nothing is saved.
/// Owned by Member 4 (Dilnavoz Sultonova).
class MemberNotifier extends Notifier<List<Roommate>> {
  bool _loading = true;
  bool _loadFailed = false;

  /// Changes made while loading, applied again on top of the loaded list.
  final List<List<Roommate> Function(List<Roommate>)> _pending = [];

  @override
  List<Roommate> build() {
    _loading = true;
    _loadFailed = false;
    _pending.clear();
    _loadSaved();
    // On a refresh, keep showing the current list until the new one arrives.
    return stateOrNull ?? demoRoommates;
  }

  Future<void> _loadSaved() async {
    final storage = ref.read(memberStorageProvider);
    try {
      final saved = await storage.loadMembers();
      if (!ref.mounted) return;
      var next = saved ?? demoRoommates;
      for (final change in _pending) {
        next = change(next);
      }
      state = next;
      _loading = false;
      // First launch (nothing saved yet) or changes made while loading.
      if (saved == null || _pending.isNotEmpty) {
        _pending.clear();
        await _save(next);
      }
    } catch (error) {
      // Storage unavailable or damaged: keep what is shown, save nothing.
      _loading = false;
      _loadFailed = true;
      _pending.clear();
      debugPrint('Could not load roommates: $error');
    }
  }

  void addMember(Roommate roommate) {
    _change((list) => [...list, roommate]);
  }

  void updateMember(Roommate updated) {
    _change((list) => [
          for (final roommate in list)
            roommate.id == updated.id ? updated : roommate,
        ]);
  }

  void removeMember(String memberId) {
    _change(
      (list) => list.where((roommate) => roommate.id != memberId).toList(),
    );
  }

  void _change(List<Roommate> Function(List<Roommate>) change) {
    state = change(state);
    if (_loading) {
      _pending.add(change);
      return;
    }
    if (_loadFailed) {
      debugPrint('Roommates not saved: the saved list could not be loaded.');
      return;
    }
    _save(state);
  }

  Future<void> _save(List<Roommate> roommates) async {
    try {
      await ref.read(memberStorageProvider).saveMembers(roommates);
    } catch (error) {
      debugPrint('Could not save roommates: $error');
    }
  }
}

final memberProvider = NotifierProvider<MemberNotifier, List<Roommate>>(
  MemberNotifier.new,
);

/// Roommates that belong to [groupId].
List<Roommate> roommatesInGroup(List<Roommate> roommates, String groupId) {
  return roommates.where((roommate) => roommate.groupId == groupId).toList();
}

/// Finds one roommate by id, or null when it does not exist.
Roommate? findRoommate(List<Roommate> roommates, String memberId) {
  for (final roommate in roommates) {
    if (roommate.id == memberId) return roommate;
  }
  return null;
}

// ---------------- REST API (Screens 26-28) ----------------

/// Single shared REST client. Tests override this with a fake service.
final currencyApiServiceProvider = Provider<CurrencyApiService>(
  (ref) => CurrencyApiService(),
);

/// Loads live UZS exchange rates. The UI reads it as AsyncValue:
/// loading -> spinner, error -> Error card + Retry, data -> rate list.
/// Owned by Member 4 (Dilnavoz Sultonova).
class CurrencyRatesNotifier extends AsyncNotifier<List<CurrencyRate>> {
  @override
  Future<List<CurrencyRate>> build() {
    return ref.watch(currencyApiServiceProvider).fetchRates();
  }
}

final currencyRatesProvider =
    AsyncNotifierProvider<CurrencyRatesNotifier, List<CurrencyRate>>(
  CurrencyRatesNotifier.new,
  // No automatic retries: the user decides with the Retry button.
  retry: (retryCount, error) => null,
);

/// Loads cloud expense templates with the same Loading/Error/Empty flow.
class ExpenseTemplatesNotifier extends AsyncNotifier<List<ExpenseTemplate>> {
  @override
  Future<List<ExpenseTemplate>> build() {
    return ref.watch(currencyApiServiceProvider).fetchTemplates();
  }
}

final expenseTemplatesProvider =
    AsyncNotifierProvider<ExpenseTemplatesNotifier, List<ExpenseTemplate>>(
  ExpenseTemplatesNotifier.new,
  retry: (retryCount, error) => null,
);

/// Converts a foreign [amount] into whole UZS using [rate].
/// Example: 100 USD at 12,185.77 -> 1,218,577 UZS.
int convertToUzs(double amount, CurrencyRate rate) {
  return (amount * rate.uzsPerUnit).round();
}

/// Converts whole [amountUzs] into the foreign currency of [rate].
double convertFromUzs(int amountUzs, CurrencyRate rate) {
  if (rate.uzsPerUnit == 0) return 0;
  return amountUzs / rate.uzsPerUnit;
}

/// Maps a template category name ("internet") to [ExpenseCategory].
ExpenseCategory categoryFromName(String name) {
  for (final category in ExpenseCategory.values) {
    if (category.name == name.toLowerCase()) return category;
  }
  return ExpenseCategory.groceries;
}

/// Builds a real [Expense] from a template, split equally among
/// [roommateIds] and paid by [payerId].
Expense expenseFromTemplate({
  required ExpenseTemplate template,
  required String groupId,
  required String payerId,
  required List<String> roommateIds,
}) {
  return Expense(
    id: 'exp-${DateTime.now().microsecondsSinceEpoch}',
    groupId: groupId,
    title: template.title,
    amountUzs: template.amountUzs,
    category: categoryFromName(template.category),
    paidBy: payerId,
    sharedWith: roommateIds,
    createdAt: DateTime.now(),
  );
}
