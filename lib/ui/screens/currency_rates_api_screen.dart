import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/roommate.dart';
import '../widgets/async_state_view.dart';

/// Screen 26: Live UZS exchange rates from the Central Bank of Uzbekistan
/// REST API, with Loading, Error + Retry and Empty states.
/// Owned by Member 4 (Dilnavoz Sultonova).
class CurrencyRatesApiScreen extends StatelessWidget {
  static const String routePath = '/currency-rates';

  final AsyncValue<List<CurrencyRate>> rates;
  final VoidCallback onRetry;
  final VoidCallback? onOpenConverter;

  const CurrencyRatesApiScreen({
    super.key,
    required this.rates,
    required this.onRetry,
    this.onOpenConverter,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live UZS Rates'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: onRetry,
          ),
        ],
      ),
      body: SafeArea(
        child: AsyncStateView<List<CurrencyRate>>(
          value: rates,
          onRetry: onRetry,
          isEmpty: (list) => list.isEmpty,
          loadingMessage: 'Loading rates from cbu.uz...',
          emptyTitle: 'No Rates Found',
          emptyMessage: 'The Central Bank returned no USD, EUR, RUB or KZT '
              'rates. Try again later.',
          emptyIcon: Icons.currency_exchange,
          dataBuilder: (list) => _buildRates(context, list),
        ),
      ),
      floatingActionButton: onOpenConverter == null
          ? null
          : FloatingActionButton.extended(
              onPressed: onOpenConverter,
              icon: const Icon(Icons.calculate_outlined),
              label: const Text('Converter'),
            ),
    );
  }

  Widget _buildRates(BuildContext context, List<CurrencyRate> list) {
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      onRefresh: () async => onRetry(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          Text(
            'Official CBU rates for ${list.first.date}',
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Source: cbu.uz (Central Bank of Uzbekistan)',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          for (final rate in list) _RateCard(rate: rate),
        ],
      ),
    );
  }
}

class _RateCard extends StatelessWidget {
  final CurrencyRate rate;

  const _RateCard({required this.rate});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isUp = rate.diffUzs > 0;
    final isDown = rate.diffUzs < 0;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final diffColor = isUp
        ? (isDark ? Colors.green.shade200 : Colors.green.shade700)
        : (isDown ? colorScheme.error : colorScheme.outline);

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colorScheme.primaryContainer,
          child: Text(
            rate.code,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        title: Text(
          '${rate.nominal} ${rate.code} = ${formatRate(rate.rateUzs)} UZS',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(rate.name),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isUp
                  ? Icons.arrow_upward
                  : (isDown ? Icons.arrow_downward : Icons.remove),
              size: 16,
              color: diffColor,
            ),
            Text(
              formatRate(rate.diffUzs.abs()),
              style: TextStyle(color: diffColor),
            ),
          ],
        ),
      ),
    );
  }
}

/// Formats a rate with 2 decimals and thousands separators: 12,185.77
String formatRate(double value) {
  final parts = value.toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]},',
  );
  return '$whole.${parts[1]}';
}
