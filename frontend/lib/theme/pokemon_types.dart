import 'package:flutter/material.dart';

class PokemonTypeStyle {
  const PokemonTypeStyle(this.label, this.color, this.icon);

  final String label;
  final Color color;
  final IconData icon;
}

class PokemonTypes {
  static const Map<String, PokemonTypeStyle> styles = {
    'normal': PokemonTypeStyle('Normal', Color(0xFF8A8F98), Icons.circle_outlined),
    'fire': PokemonTypeStyle('Fogo', Color(0xFFE5482B), Icons.local_fire_department_rounded),
    'water': PokemonTypeStyle('Água', Color(0xFF2F7BEA), Icons.water_drop_rounded),
    'electric': PokemonTypeStyle('Elétrico', Color(0xFFE2A600), Icons.bolt_rounded),
    'grass': PokemonTypeStyle('Planta', Color(0xFF3A9A33), Icons.eco_rounded),
    'ice': PokemonTypeStyle('Gelo', Color(0xFF22A9C9), Icons.ac_unit_rounded),
    'fighting': PokemonTypeStyle('Lutador', Color(0xFFD9631E), Icons.sports_mma_rounded),
    'poison': PokemonTypeStyle('Veneno', Color(0xFF9141CB), Icons.science_rounded),
    'ground': PokemonTypeStyle('Terrestre', Color(0xFFB36B2C), Icons.terrain_rounded),
    'flying': PokemonTypeStyle('Voador', Color(0xFF5E8FD6), Icons.air_rounded),
    'psychic': PokemonTypeStyle('Psíquico', Color(0xFFE5467D), Icons.psychology_rounded),
    'bug': PokemonTypeStyle('Inseto', Color(0xFF7D9A1B), Icons.bug_report_rounded),
    'rock': PokemonTypeStyle('Pedra', Color(0xFFA08F5A), Icons.landscape_rounded),
    'ghost': PokemonTypeStyle('Fantasma', Color(0xFF6E4C9E), Icons.blur_on_rounded),
    'dragon': PokemonTypeStyle('Dragão', Color(0xFF4F5FD9), Icons.auto_awesome_rounded),
    'dark': PokemonTypeStyle('Sombrio', Color(0xFF4F4A55), Icons.dark_mode_rounded),
    'steel': PokemonTypeStyle('Aço', Color(0xFF5C8EA3), Icons.shield_rounded),
    'fairy': PokemonTypeStyle('Fada', Color(0xFFD857B5), Icons.star_rounded),
  };

  static const List<String> order = [
    'fire', 'water', 'grass', 'electric', 'psychic', 'ice', 'dragon', 'dark', 'fairy',
    'normal', 'fighting', 'flying', 'poison', 'ground', 'rock', 'bug', 'ghost', 'steel',
  ];

  static PokemonTypeStyle styleOf(String type) =>
      styles[type.toLowerCase()] ??
      PokemonTypeStyle(_capitalize(type), const Color(0xFF8A8F98), Icons.help_outline_rounded);

  static Color colorOf(String type) => styleOf(type).color;

  static String labelOf(String type) => styleOf(type).label;

  static IconData iconOf(String type) => styleOf(type).icon;

  static Color textColorOf(String type) {
    final hsl = HSLColor.fromColor(colorOf(type));
    return hsl.withLightness((hsl.lightness * 0.78).clamp(0.0, 1.0)).toColor();
  }

  static Color primaryColorOf(List<String> types) =>
      colorOf(types.isEmpty ? 'normal' : types.first);

  static String _capitalize(String value) =>
      value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);
}

class TypeChart {
  static const Map<String, Map<String, double>> _chart = {
    'normal': {'rock': 0.5, 'ghost': 0, 'steel': 0.5},
    'fire': {
      'fire': 0.5, 'water': 0.5, 'grass': 2, 'ice': 2, 'bug': 2, 'rock': 0.5, 'dragon': 0.5,
      'steel': 2,
    },
    'water': {'fire': 2, 'water': 0.5, 'grass': 0.5, 'ground': 2, 'rock': 2, 'dragon': 0.5},
    'electric': {
      'water': 2, 'electric': 0.5, 'grass': 0.5, 'ground': 0, 'flying': 2, 'dragon': 0.5,
    },
    'grass': {
      'fire': 0.5, 'water': 2, 'grass': 0.5, 'poison': 0.5, 'ground': 2, 'flying': 0.5,
      'bug': 0.5, 'rock': 2, 'dragon': 0.5, 'steel': 0.5,
    },
    'ice': {
      'fire': 0.5, 'water': 0.5, 'grass': 2, 'ice': 0.5, 'ground': 2, 'flying': 2, 'dragon': 2,
      'steel': 0.5,
    },
    'fighting': {
      'normal': 2, 'ice': 2, 'poison': 0.5, 'flying': 0.5, 'psychic': 0.5, 'bug': 0.5,
      'rock': 2, 'ghost': 0, 'dark': 2, 'steel': 2, 'fairy': 0.5,
    },
    'poison': {
      'grass': 2, 'poison': 0.5, 'ground': 0.5, 'rock': 0.5, 'ghost': 0.5, 'steel': 0,
      'fairy': 2,
    },
    'ground': {
      'fire': 2, 'electric': 2, 'grass': 0.5, 'poison': 2, 'flying': 0, 'bug': 0.5, 'rock': 2,
      'steel': 2,
    },
    'flying': {
      'electric': 0.5, 'grass': 2, 'fighting': 2, 'bug': 2, 'rock': 0.5, 'steel': 0.5,
    },
    'psychic': {'fighting': 2, 'poison': 2, 'psychic': 0.5, 'dark': 0, 'steel': 0.5},
    'bug': {
      'fire': 0.5, 'grass': 2, 'fighting': 0.5, 'poison': 0.5, 'flying': 0.5, 'psychic': 2,
      'ghost': 0.5, 'dark': 2, 'steel': 0.5, 'fairy': 0.5,
    },
    'rock': {
      'fire': 2, 'ice': 2, 'fighting': 0.5, 'ground': 0.5, 'flying': 2, 'bug': 2, 'steel': 0.5,
    },
    'ghost': {'normal': 0, 'psychic': 2, 'ghost': 2, 'dark': 0.5},
    'dragon': {'dragon': 2, 'steel': 0.5, 'fairy': 0},
    'dark': {'fighting': 0.5, 'psychic': 2, 'ghost': 2, 'dark': 0.5, 'fairy': 0.5},
    'steel': {
      'fire': 0.5, 'water': 0.5, 'electric': 0.5, 'ice': 2, 'rock': 2, 'steel': 0.5,
      'fairy': 2,
    },
    'fairy': {
      'fire': 0.5, 'fighting': 2, 'poison': 0.5, 'dragon': 2, 'dark': 2, 'steel': 0.5,
    },
  };

  static double multiplier(String attackType, List<String> defenderTypes) {
    final row = _chart[attackType.toLowerCase()] ?? const {};
    return defenderTypes.fold(1.0, (total, type) => total * (row[type.toLowerCase()] ?? 1.0));
  }
}
