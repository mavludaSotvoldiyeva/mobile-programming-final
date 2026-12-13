import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/roommate.dart';

/// Error with a short, user-friendly message shown on the Error card.
class CurrencyApiException implements Exception {
  final String message;

  const CurrencyApiException(this.message);

  @override
  String toString() => message;
}

/// REST API client for live UZS exchange rates (Central Bank of Uzbekistan)
/// and cloud expense templates (JSON file hosted in our GitHub repo).
/// Owned by Member 4 (Dilnavoz Sultonova).
class CurrencyApiService {
  static const String ratesUrl =
      'https://cbu.uz/uz/arkhiv-kursov-valyut/json/';
  static const String templatesUrl =
      'https://raw.githubusercontent.com/nurlan-maxsudov/'
      'mobile-programming-final/main/api/templates.json';

  /// Currencies shown in the app, in this order.
  static const List<String> trackedCurrencies = ['USD', 'EUR', 'RUB', 'KZT'];

  final http.Client _client;
  final Duration timeout;

  CurrencyApiService({
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  /// GET today's official rates and keep only [trackedCurrencies].
  Future<List<CurrencyRate>> fetchRates() async {
    final decoded = await _getJson(ratesUrl);
    return parseCbuRates(decoded);
  }

  /// GET the list of expense templates.
  Future<List<ExpenseTemplate>> fetchTemplates() async {
    final decoded = await _getJson(templatesUrl);
    return parseTemplates(decoded);
  }

  /// Turns the decoded CBU JSON list into [CurrencyRate] objects.
  static List<CurrencyRate> parseCbuRates(dynamic decoded) {
    if (decoded is! List) {
      throw const CurrencyApiException('Unexpected rates format from CBU.');
    }
    final rates = decoded
        .whereType<Map<String, dynamic>>()
        .map(CurrencyRate.fromCbuJson)
        .where((rate) => trackedCurrencies.contains(rate.code))
        .toList();
    rates.sort(
      (a, b) => trackedCurrencies
          .indexOf(a.code)
          .compareTo(trackedCurrencies.indexOf(b.code)),
    );
    return rates;
  }

  /// Turns the decoded templates JSON list into [ExpenseTemplate] objects.
  static List<ExpenseTemplate> parseTemplates(dynamic decoded) {
    if (decoded is! List) {
      throw const CurrencyApiException('Unexpected templates format.');
    }
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ExpenseTemplate.fromJson)
        .toList();
  }

  Future<dynamic> _getJson(String url) async {
    final http.Response response;
    try {
      response = await _client.get(Uri.parse(url)).timeout(timeout);
    } on TimeoutException {
      throw const CurrencyApiException(
        'The server took too long to respond. Check your connection.',
      );
    } on http.ClientException {
      throw const CurrencyApiException(
        'No internet connection. Please try again.',
      );
    }

    if (response.statusCode != 200) {
      throw CurrencyApiException(
        'Server error (${response.statusCode}). Please try again later.',
      );
    }

    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const CurrencyApiException('The server sent invalid data.');
    }
  }
}
