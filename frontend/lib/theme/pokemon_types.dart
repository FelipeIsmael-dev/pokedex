import 'package:flutter/material.dart';

/// Colors and labels for the Pokemon types, used by the chips and filters.
class PokemonTypes {
  static const Map<String, Color> colors = {
    'normal': Color(0xFF9FA19F),
    'fire': Color(0xFFE62829),
    'water': Color(0xFF2980EF),
    'electric': Color(0xFFFAC000),
    'grass': Color(0xFF3FA129),
    'ice': Color(0xFF3FD8FF),
    'fighting': Color(0xFFFF8000),
    'poison': Color(0xFF9141CB),
    'ground': Color(0xFF915121),
    'flying': Color(0xFF81B9EF),
    'psychic': Color(0xFFEF4179),
    'bug': Color(0xFF91A119),
    'rock': Color(0xFFAFA981),
    'ghost': Color(0xFF704170),
    'dragon': Color(0xFF5060E1),
    'dark': Color(0xFF50413F),
    'steel': Color(0xFF60A1B8),
    'fairy': Color(0xFFEF70EF),
  };

  /// Types offered as quick filters on the home screen.
  static const List<String> quickFilters = [
    'fire',
    'water',
    'grass',
    'electric',
    'psychic',
    'rock',
    'flying',
    'poison',
    'bug',
    'normal',
    'ground',
    'fighting',
    'ice',
    'dragon',
    'dark',
    'steel',
    'fairy',
    'ghost',
  ];

  static const Map<String, String> labelsPtBr = {
    'normal': 'Normal',
    'fire': 'Fogo',
    'water': 'Agua',
    'electric': 'Eletrico',
    'grass': 'Planta',
    'ice': 'Gelo',
    'fighting': 'Lutador',
    'poison': 'Venenoso',
    'ground': 'Terrestre',
    'flying': 'Voador',
    'psychic': 'Psiquico',
    'bug': 'Inseto',
    'rock': 'Pedra',
    'ghost': 'Fantasma',
    'dragon': 'Dragao',
    'dark': 'Sombrio',
    'steel': 'Aco',
    'fairy': 'Fada',
  };

  static Color colorOf(String type) =>
      colors[type.toLowerCase()] ?? const Color(0xFF9FA19F);

  static String labelOf(String type) {
    final key = type.toLowerCase();
    return labelsPtBr[key] ??
        (key.isEmpty ? key : key[0].toUpperCase() + key.substring(1));
  }
}
