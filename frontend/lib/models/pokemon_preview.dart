import 'base_stats.dart';

/// Result of GET /api/pokemons/search/:nameOrId - a Pokemon from the PokeAPI
/// that has not been captured yet.
class PokemonPreview {
  final int pokemonId;
  final String name;
  final int? height;
  final int? weight;
  final int? baseExperience;
  final List<String> types;
  final List<String> abilities;
  final String? spriteUrl;
  final String? artworkUrl;
  final BaseStats stats;

  const PokemonPreview({
    required this.pokemonId,
    required this.name,
    required this.height,
    required this.weight,
    required this.baseExperience,
    required this.types,
    required this.abilities,
    required this.spriteUrl,
    required this.artworkUrl,
    required this.stats,
  });

  factory PokemonPreview.fromJson(Map<String, dynamic> json) {
    return PokemonPreview(
      pokemonId: (json['pokemonId'] as num).toInt(),
      name: json['name'] as String,
      height: (json['height'] as num?)?.toInt(),
      weight: (json['weight'] as num?)?.toInt(),
      baseExperience: (json['baseExperience'] as num?)?.toInt(),
      types: (json['types'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      abilities: (json['abilities'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      spriteUrl: json['spriteUrl'] as String?,
      artworkUrl: json['artworkUrl'] as String?,
      stats: BaseStats.fromJson(
        (json['stats'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}
