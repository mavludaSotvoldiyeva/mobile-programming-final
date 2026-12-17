import 'package:flutter/material.dart';

import 'uzs_format.dart';

/// A small rounded pill showing a net balance in UZS:
/// green "+150,000 UZS" to receive, red "-50,000 UZS" to pay,
/// or a neutral "0 UZS" when the roommate is settled.
class BalanceBadge extends StatelessWidget {
  final int amountUzs;

  const BalanceBadge({super.key, required this.amountUzs});

  /// The text colour for [amountUzs]: green above 0, the theme's error
  /// colour below 0, and the normal text colour at 0. Readable in light
  /// and dark mode, so screens can reuse it for labels next to the badge.
  static Color colorFor(BuildContext context, int amountUzs) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (amountUzs > 0) {
      return isDark ? Colors.green.shade200 : Colors.green.shade800;
    }
    if (amountUzs < 0) return scheme.error;
    return scheme.onSurface;
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(context, amountUzs);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        formatUzs(amountUzs, signed: true),
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }
}
