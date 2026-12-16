import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:split_split/data/currency_api_service.dart';
import 'package:split_split/models/roommate.dart';
import 'package:split_split/state/member_api_provider.dart';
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
}
