/// Formats whole Uzbek soums with thousands separators, e.g. "50,000 UZS".
/// With [signed], positive amounts get "+" and negative amounts get "-".
String formatUzs(int amount, {bool signed = false}) {
  final digits = amount.abs().toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]},',
  );
  final sign = amount < 0 ? '-' : (signed && amount > 0 ? '+' : '');
  return '$sign$digits UZS';
}

/// Formats a date and time as "2026-12-12 14:05" without extra packages.
String formatDateTime(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${value.year}-${two(value.month)}-${two(value.day)} '
      '${two(value.hour)}:${two(value.minute)}';
}
