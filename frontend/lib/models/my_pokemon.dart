import 'base_stats.dart';

/// A Pokemon saved in the user's collection (GET/POST/PUT /api/my-pokemons).
class MyPokemon {
  final int id;
  final int pokemonId;
  final String name;
  final String nickname;
  final int level;
  final String notes;
  final String? spriteUrl;
  final String? artworkUrl;
  final List<String> types;
  final BaseStats stats;
  final int? height;
  final int? weight;
  final String? createdAt;
  final String? updatedAt;

  const MyPokemon({
    required this.id,
    required this.pokemonId,
    required this.name,
    required this.nickname,
    required this.level,
    required this.notes,
    required this.spriteUrl,
    required this.artworkUrl,
    required this.types,
    required this.stats,
    required this.height,
    required this.weight,
    this.createdAt,
    this.updatedAt,
  });

  factory MyPokemon.fromJson(Map<String, dynamic> json) {
    return MyPokemon(
      id: (json['id'] as num).toInt(),
      pokemonId: (json['pokemonId'] as num).toInt(),
      name: json['name'] as String,
      nickname: json['nickname'] as String? ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
      notes: json['notes'] as String? ?? '',
      spriteUrl: json['spriteUrl'] as String?,
      artworkUrl: json['artworkUrl'] as String?,
      types: (json['types'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      stats: BaseStats.fromJson(
        (json['stats'] as Map<String, dynamic>?) ?? const {},
      ),
      height: (json['height'] as num?)?.toInt(),
      weight: (json['weight'] as num?)?.toInt(),
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  /// Payload for PUT /api/my-pokemons/:id
  Map<String, dynamic> toJson() => {
        'nickname': nickname,
        'level': level,
        'notes': notes,
      };

  MyPokemon copyWith({String? nickname, int? level, String? notes}) {
    return MyPokemon(
      id: id,
      pokemonId: pokemonId,
      name: name,
      nickname: nickname ?? this.nickname,
      level: level ?? this.level,
      notes: notes ?? this.notes,
      spriteUrl: spriteUrl,
      artworkUrl: artworkUrl,
      types: types,
      stats: stats,
      height: height,
      weight: weight,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
