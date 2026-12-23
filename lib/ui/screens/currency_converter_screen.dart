import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/roommate.dart';
import '../../state/member_api_provider.dart';
import '../widgets/async_state_view.dart';
import '../widgets/uzs_format.dart';
import 'currency_rates_api_screen.dart';

/// Screen 27: Converts rent or bills between USD/EUR/RUB/KZT and UZS
/// using the live CBU rates, before adding them as an expense.
/// Owned by Member 4 (Dilnavoz Sultonova).
class CurrencyConverterScreen extends StatefulWidget {
  static const String routePath = '/currency-converter';

  final AsyncValue<List<CurrencyRate>> rates;
  final VoidCallback onRetry;

  const CurrencyConverterScreen({
    super.key,
    required this.rates,
    required this.onRetry,
  });

  @override
  State<CurrencyConverterScreen> createState() =>
      _CurrencyConverterScreenState();
}

class _CurrencyConverterScreenState extends State<CurrencyConverterScreen> {
  final _amountController = TextEditingController();
  String _selectedCode = 'USD';
  bool _toUzs = true;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  double? get _amount {
    final cleaned = _amountController.text.replaceAll(',', '').trim();
    final value = double.tryParse(cleaned);
    // isFinite rejects typed values like "1e999" or "NaN".
    if (value == null || !value.isFinite || value <= 0) return null;
    return value;
  }

  CurrencyRate _selectedRate(List<CurrencyRate> list) {
    return list.firstWhere(
      (rate) => rate.code == _selectedCode,
      orElse: () => list.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Currency Converter'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: AsyncStateView<List<CurrencyRate>>(
          value: widget.rates,
          onRetry: widget.onRetry,
          isEmpty: (list) => list.isEmpty,
          loadingMessage: 'Loading live rates...',
          emptyTitle: 'No Rates Available',
          emptyMessage: 'Live rates are needed to convert. Try again later.',
          emptyIcon: Icons.currency_exchange,
          dataBuilder: _buildConverter,
        ),
      ),
    );
  }

  Widget _buildConverter(List<CurrencyRate> list) {
    final rate = _selectedRate(list);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final amount = _amount;

    String? result;
    if (amount != null) {
      result = _toUzs
          ? formatUzs(convertToUzs(amount, rate))
          : '${formatRate(convertFromUzs(amount.round(), rate))} ${rate.code}';
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: true, label: Text('${rate.code} → UZS')),
            ButtonSegment(value: false, label: Text('UZS → ${rate.code}')),
          ],
          selected: {_toUzs},
          onSelectionChanged: (selection) =>
              setState(() => _toUzs = selection.first),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: rate.code,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Currency',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.public),
          ),
          items: [
            for (final item in list)
              DropdownMenuItem(
                value: item.code,
                child: Text(
                  '${item.code} - ${item.name}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (code) {
            if (code != null) setState(() => _selectedCode = code);
          },
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: _toUzs ? 'Amount in ${rate.code}' : 'Amount in UZS',
            hintText: _toUzs ? 'e.g. 400 (monthly rent)' : 'e.g. 500000',
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.payments_outlined),
            suffixText: _toUzs ? rate.code : 'UZS',
            errorText: _amountController.text.isNotEmpty && amount == null
                ? 'Enter a number greater than 0'
                : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 24),
        Card(
          color: colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text('Result', style: textTheme.labelLarge),
                const SizedBox(height: 8),
                Text(
                  result ?? '—',
                  key: const Key('converter-result'),
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onPrimaryContainer,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  '1 ${rate.code} = ${formatRate(rate.uzsPerUnit)} UZS '
                  '(CBU, ${rate.date})',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
