import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/roommate.dart';

/// Saves the roommates of every apartment group on the phone as one JSON
/// list in shared_preferences, so they survive an app restart.
/// Owned by Member 4 (Dilnavoz Sultonova).
class MemberStorageService {
  static const String storageKey = 'splitsplit_members_v1';

  /// Returns the saved roommates, or null when nothing was saved yet
  /// (first launch). An empty list means the user removed everyone.
  /// Throws [FormatException] when the saved data is broken.
  Future<List<Roommate>?> loadMembers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const FormatException('Saved roommates are not a list.');
      }
      return [
        for (final item in decoded)
          Roommate.fromJson(item as Map<String, dynamic>),
      ];
    } on FormatException {
      rethrow;
    } catch (error) {
      // Wrong types inside the saved JSON, e.g. a missing name.
      throw FormatException('Saved roommates are damaged: $error');
    }
  }

  /// Replaces the saved list with [roommates].
  Future<void> saveMembers(List<Roommate> roommates) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode([
      for (final roommate in roommates) roommate.toJson(),
    ]);
    final saved = await prefs.setString(storageKey, raw);
    if (!saved) {
      throw StateError('Could not save roommates on this device.');
    }
  }
}
