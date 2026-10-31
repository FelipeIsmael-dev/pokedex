/// Base stats returned by the backend for a Pokemon.
class BaseStats {
  final int hp;
  final int attack;
  final int defense;
  final int specialAttack;
  final int specialDefense;
  final int speed;

  const BaseStats({
    required this.hp,
    required this.attack,
    required this.defense,
    required this.specialAttack,
    required this.specialDefense,
    required this.speed,
  });

  factory BaseStats.fromJson(Map<String, dynamic> json) {
    int read(String key) => (json[key] as num?)?.toInt() ?? 0;
    return BaseStats(
      hp: read('hp'),
      attack: read('attack'),
      defense: read('defense'),
      specialAttack: read('specialAttack'),
      specialDefense: read('specialDefense'),
      speed: read('speed'),
    );
  }

  Map<String, dynamic> toJson() => {
        'hp': hp,
        'attack': attack,
        'defense': defense,
        'specialAttack': specialAttack,
        'specialDefense': specialDefense,
        'speed': speed,
      };

  /// Label/value pairs in the order the detail screen shows them.
  List<(String, int)> get entries => [
        ('HP', hp),
        ('Attack', attack),
        ('Defense', defense),
        ('Sp. Atk', specialAttack),
        ('Sp. Def', specialDefense),
        ('Speed', speed),
      ];

  int get total =>
      hp + attack + defense + specialAttack + specialDefense + speed;
}
