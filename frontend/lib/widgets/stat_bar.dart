import 'package:flutter/material.dart';

import '../models/base_stats.dart';
import '../theme/app_theme.dart';
import '../theme/stat_styles.dart';

class StatBar extends StatelessWidget {
  const StatBar({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    this.max = 200,
  });

  final String label;
  final int value;
  final Color color;
  final int max;

  @override
  Widget build(BuildContext context) {
    final fraction = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            child: Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.muted),
            ),
          ),
          SizedBox(
            width: 34,
            child: Text(
              '$value',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(child: ProgressTrack(fraction: fraction, color: color)),
        ],
      ),
    );
  }
}

class ProgressTrack extends StatelessWidget {
  const ProgressTrack({
    super.key,
    required this.fraction,
    required this.color,
    this.height = 8,
    this.reverse = false,
  });

  final double fraction;
  final Color color;
  final double height;
  final bool reverse;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceTint,
        borderRadius: BorderRadius.circular(height),
      ),
      alignment: reverse ? Alignment.centerRight : Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: fraction.clamp(0.0, 1.0),
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(height),
          ),
        ),
      ),
    );
  }
}

class BaseStatsPanel extends StatelessWidget {
  const BaseStatsPanel({super.key, required this.stats, this.title = 'Base Stats'});

  final BaseStats stats;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.blueSoft,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                'Total ${stats.total} BST',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.blue),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final stat in StatStyles.all)
          StatBar(label: stat.short, value: stat.valueOf(stats), color: stat.color),
      ],
    );
  }
}
