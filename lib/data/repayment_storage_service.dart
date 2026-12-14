import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/repayment.dart';

/// Saves recorded repayments on the phone as one JSON list in
/// shared_preferences, so they survive an app restart.
/// Balances and debts are never saved: they are always recalculated
/// from expenses and these repayments.
class RepaymentStorageService {
  static const String storageKey = 'splitsplit_repayments_v1';

  /// Returns the saved repayments, or an empty list when nothing is saved.
  /// Throws [FormatException] when the saved data is broken, so the caller
  /// can show an error instead of silently losing the ledger.
  Future<List<Repayment>> loadRepayments() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const FormatException('Saved repayments are not a list.');
      }
      return [
        for (final item in decoded)
          Repayment.fromJson(item as Map<String, dynamic>),
      ];
    } on FormatException {
      rethrow;
    } catch (error) {
      // Wrong types or failed Repayment validation in the saved JSON.
      throw FormatException('Saved repayments are damaged: $error');
    }
  }

  /// Replaces the saved list with [repayments].
  Future<void> saveRepayments(List<Repayment> repayments) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode([
      for (final repayment in repayments) repayment.toJson(),
    ]);
    final saved = await prefs.setString(storageKey, raw);
    if (!saved) {
      throw StateError('Could not save repayments on this device.');
    }
  }
}
