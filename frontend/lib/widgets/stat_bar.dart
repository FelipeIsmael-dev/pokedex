import 'package:flutter/material.dart';

/// Label + LinearProgressIndicator + value, used on the detail and
/// comparison screens. [max] is the scale the bar is drawn against.
class StatBar extends StatelessWidget {
  const StatBar({
    super.key,
    required this.label,
    required this.value,
    this.max = 255,
    this.color,
    this.highlight = false,
    this.labelWidth = 70,
  });

  final String label;
  final int value;
  final int max;
  final Color? color;
  final bool highlight;
  final double labelWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final barColor = color ?? theme.colorScheme.primary;
    final fraction = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: labelWidth,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: highlight ? 14 : 10,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (highlight)
                  const Padding(
                    padding: EdgeInsets.only(right: 2),
                    child: Icon(Icons.emoji_events, size: 14, color: Color(0xFFFAC000)),
                  ),
                Text(
                  '$value',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
