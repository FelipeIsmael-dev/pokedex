import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/pokemon_types.dart';

class TypeChip extends StatelessWidget {
  const TypeChip({super.key, required this.type, this.dense = false});

  final String type;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final style = PokemonTypes.styleOf(type);
    final textColor = PokemonTypes.textColorOf(type);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 7 : 10, vertical: dense ? 3 : 5),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: dense ? 10 : 13, color: textColor),
          SizedBox(width: dense ? 3 : 4),
          Text(
            style.label.toUpperCase(),
            style: TextStyle(
              color: textColor,
              fontSize: dense ? 9.5 : 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class TypeChips extends StatelessWidget {
  const TypeChips({
    super.key,
    required this.types,
    this.dense = false,
    this.alignment = WrapAlignment.start,
  });

  final List<String> types;
  final bool dense;
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: dense ? 4 : 6,
      runSpacing: 4,
      alignment: alignment,
      children: [for (final type in types) TypeChip(type: type, dense: dense)],
    );
  }
}
