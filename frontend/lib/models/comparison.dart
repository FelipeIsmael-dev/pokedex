import 'my_pokemon.dart';

/// One Pokemon's value for a single stat inside a comparison.
class ComparisonValue {
  final int id;
  final String nickname;
  final int value;
  final bool isHighest;

  const ComparisonValue({
    required this.id,
    required this.nickname,
    required this.value,
    required this.isHighest,
  });

  factory ComparisonValue.fromJson(Map<String, dynamic> json) {
    return ComparisonValue(
      id: (json['id'] as num).toInt(),
      nickname: json['nickname'] as String? ?? '',
      value: (json['value'] as num?)?.toInt() ?? 0,
      isHighest: json['isHighest'] as bool? ?? false,
    );
  }
}

/// One row of the comparison: a stat and every Pokemon's value for it.
class ComparisonRow {
  final String stat;
  final int max;
  final List<ComparisonValue> values;

  const ComparisonRow({
    required this.stat,
    required this.max,
    required this.values,
  });

  factory ComparisonRow.fromJson(Map<String, dynamic> json) {
    return ComparisonRow(
      stat: json['stat'] as String,
      max: (json['max'] as num?)?.toInt() ?? 0,
      values: (json['values'] as List<dynamic>? ?? const [])
          .map((e) => ComparisonValue.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static const _labels = {
    'hp': 'HP',
    'attack': 'Attack',
    'defense': 'Defense',
    'specialAttack': 'Sp. Atk',
    'specialDefense': 'Sp. Def',
    'speed': 'Speed',
  };

  String get label => _labels[stat] ?? stat;
}

/// Response of GET /api/my-pokemons/compare?ids=1,2
class PokemonComparison {
  final List<MyPokemon> pokemons;
  final List<ComparisonRow> comparison;
  final ComparisonRow levelComparison;

  const PokemonComparison({
    required this.pokemons,
    required this.comparison,
    required this.levelComparison,
  });

  factory PokemonComparison.fromJson(Map<String, dynamic> json) {
    final level = (json['levelComparison'] as Map<String, dynamic>?) ?? const {};
    return PokemonComparison(
      pokemons: (json['pokemons'] as List<dynamic>? ?? const [])
          .map((e) => MyPokemon.fromJson(e as Map<String, dynamic>))
          .toList(),
      comparison: (json['comparison'] as List<dynamic>? ?? const [])
          .map((e) => ComparisonRow.fromJson(e as Map<String, dynamic>))
          .toList(),
      levelComparison: ComparisonRow(
        stat: 'level',
        max: (level['max'] as num?)?.toInt() ?? 0,
        values: ((level['values'] as List<dynamic>?) ?? const [])
            .map((e) => ComparisonValue.fromJson(e as Map<String, dynamic>))
            .toList(),
      ),
    );
  }
}
