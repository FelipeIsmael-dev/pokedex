import 'package:flutter/material.dart';

import '../models/base_stats.dart';

class StatStyle {
  const StatStyle({
    required this.key,
    required this.short,
    required this.name,
    required this.color,
    required this.icon,
    required this.insight,
  });

  final String key;
  final String short;
  final String name;
  final Color color;
  final IconData icon;
  final String insight;

  int valueOf(BaseStats stats) => stats.valueOf(key);
}

class StatStyles {
  static const all = [
    StatStyle(
      key: 'hp',
      short: 'HP',
      name: 'HP',
      color: Color(0xFF16A34A),
      icon: Icons.favorite_rounded,
      insight: 'Aguenta mais golpes antes de desmaiar.',
    ),
    StatStyle(
      key: 'attack',
      short: 'ATK',
      name: 'Ataque',
      color: Color(0xFFDC2626),
      icon: Icons.flash_on_rounded,
      insight: 'Causa mais dano com golpes físicos.',
    ),
    StatStyle(
      key: 'defense',
      short: 'DEF',
      name: 'Defesa',
      color: Color(0xFFF59E0B),
      icon: Icons.shield_rounded,
      insight: 'Capacidade superior de absorção de dano físico.',
    ),
    StatStyle(
      key: 'specialAttack',
      short: 'SP.ATK',
      name: 'Ataque Especial',
      color: Color(0xFF2563EB),
      icon: Icons.whatshot_rounded,
      insight: 'Potencial de explosão com golpes especiais elementais.',
    ),
    StatStyle(
      key: 'specialDefense',
      short: 'SP.DEF',
      name: 'Defesa Especial',
      color: Color(0xFFEA7A1F),
      icon: Icons.health_and_safety_rounded,
      insight: 'Resiste melhor a golpes especiais.',
    ),
    StatStyle(
      key: 'speed',
      short: 'SPD',
      name: 'Velocidade',
      color: Color(0xFF0EA5E9),
      icon: Icons.speed_rounded,
      insight: 'Garante prioridade de turno na maioria dos confrontos.',
    ),
  ];

  static StatStyle of(String key) =>
      all.firstWhere((style) => style.key == key, orElse: () => all.first);
}
