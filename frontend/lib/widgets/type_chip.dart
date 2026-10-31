import 'package:flutter/material.dart';

import '../theme/pokemon_types.dart';

/// Small colored badge with the Pokemon type name.
class TypeChip extends StatelessWidget {
  const TypeChip({super.key, required this.type, this.dense = false});

  final String type;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final color = PokemonTypes.colorOf(type);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 6 : 10,
        vertical: dense ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        PokemonTypes.labelOf(type),
        style: TextStyle(
          color: Colors.white,
          fontSize: dense ? 10 : 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
