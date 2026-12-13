import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reusable wrapper that renders the three network states required on
/// every REST API / AI screen: Loading, Error (with Retry) and Empty.
/// When data is available and not empty, [dataBuilder] draws the content.
/// Owned by Member 4 (Dilnavoz Sultonova).
class AsyncStateView<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) dataBuilder;
  final VoidCallback onRetry;

  /// Decides whether loaded data counts as "empty". Defaults to never empty.
  final bool Function(T data)? isEmpty;

  final String loadingMessage;
  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;

  const AsyncStateView({
    super.key,
    required this.value,
    required this.dataBuilder,
    required this.onRetry,
    this.isEmpty,
    this.loadingMessage = 'Loading...',
    this.emptyTitle = 'Nothing Here Yet',
    this.emptyMessage = 'No data was found.',
    this.emptyIcon = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) {
    // After Retry, show the spinner again instead of the old error.
    if (value.isLoading) {
      return _buildLoading(context);
    }
    return value.when(
      loading: () => _buildLoading(context),
      error: (error, _) => _buildError(context, error),
      data: (data) {
        if (isEmpty != null && isEmpty!(data)) {
          return _buildEmpty(context);
        }
        return dataBuilder(data);
      },
    );
  }

  Widget _buildLoading(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(loadingMessage),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          color: colorScheme.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_outlined,
                  size: 56,
                  color: colorScheme.onErrorContainer,
                ),
                const SizedBox(height: 12),
                Text(
                  'Something went wrong',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: colorScheme.onErrorContainer,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colorScheme.onErrorContainer),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(emptyIcon, size: 72, color: colorScheme.primary),
            const SizedBox(height: 16),
            Text(emptyTitle, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              emptyMessage,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }
}
