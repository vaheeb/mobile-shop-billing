import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A text widget that displays money amounts with overflow protection.
/// If the formatted text exceeds [maxChars], it truncates with "..." and
/// shows the full amount in a popup dialog on tap.
class MoneyText extends StatelessWidget {
  final double amount;
  final String currency;
  final String prefix; // e.g., "+", "-", ""
  final TextStyle? style;
  final int maxChars;
  final TextAlign? textAlign;

  const MoneyText({
    super.key,
    required this.amount,
    required this.currency,
    this.prefix = '',
    this.style,
    this.maxChars = 14,
    this.textAlign,
  });

  String get _formatted => '$prefix$currency${NumberFormat('#,##0.00').format(amount)}';

  bool get _isOverflow => _formatted.length > maxChars;

  String get _display => _isOverflow ? '${_formatted.substring(0, maxChars)}...' : _formatted;

  @override
  Widget build(BuildContext context) {
    final textWidget = Text(
      _display,
      style: style,
      textAlign: textAlign,
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );

    if (!_isOverflow) return textWidget;

    return GestureDetector(
      onTap: () => _showFullAmount(context),
      child: textWidget,
    );
  }

  void _showFullAmount(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E2135) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Full Amount', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: SelectableText(
          _formatted,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: style?.color ?? (isDark ? Colors.white : Colors.black87),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
