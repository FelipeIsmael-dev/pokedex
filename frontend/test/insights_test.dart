import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_app/models/base_stats.dart';
import 'package:pokedex_app/models/my_pokemon.dart';
import 'package:pokedex_app/theme/pokemon_types.dart';
import 'package:pokedex_app/utils/comparison_insights.dart';
import 'package:pokedex_app/utils/pokemon_format.dart';

MyPokemon pokemon(int id, String name, List<String> types, BaseStats stats) => MyPokemon(
      id: id,
      pokemonId: id,
      name: name,
      nickname: name,
      level: 50,
      notes: '',
      spriteUrl: null,
      artworkUrl: null,
      types: types,
      stats: stats,
      height: 10,
      weight: 100,
    );

const charizardStats = BaseStats(
  hp: 78, attack: 84, defense: 78, specialAttack: 109, specialDefense: 85, speed: 100,
);
const blastoiseStats = BaseStats(
  hp: 79, attack: 83, defense: 100, specialAttack: 85, specialDefense: 105, speed: 78,
);

void main() {
  group('TypeChart', () {
    test('multiplica a efetividade contra tipos duplos', () {
      expect(TypeChart.multiplier('water', ['fire', 'flying']), 2);
      expect(TypeChart.multiplier('ice', ['dragon', 'ground']), 4);
      expect(TypeChart.multiplier('electric', ['ground']), 0);
      expect(TypeChart.multiplier('fire', ['water']), 0.5);
      expect(TypeChart.multiplier('normal', ['fire']), 1);
    });
  });

  group('ElementalAdvantage', () {
    test('favorece a agua contra o fogo', () {
      final charizard = pokemon(6, 'charizard', ['fire', 'flying'], charizardStats);
      final blastoise = pokemon(9, 'blastoise', ['water'], blastoiseStats);

      final advantage = ElementalAdvantage.between(charizard, blastoise);

      expect(advantage.favoredIndex, 1);
      expect(advantage.favoredAttack!.attackType, 'water');
      expect(advantage.favoredAttack!.multiplier, 2);
      expect(advantage.opposingAttack!.attackType, 'flying');
      expect(advantage.opposingAttack!.multiplier, 1);
      expect(TypeChart.multiplier('fire', blastoise.types), 0.5);
    });

    test('retorna empate quando os tipos se anulam', () {
      final a = pokemon(1, 'a', ['normal'], charizardStats);
      final b = pokemon(2, 'b', ['normal'], blastoiseStats);

      expect(ElementalAdvantage.between(a, b).favoredIndex, isNull);
    });
  });

  group('StatHighlight', () {
    test('ordena as maiores diferencas', () {
      final charizard = pokemon(6, 'charizard', ['fire'], charizardStats);
      final blastoise = pokemon(9, 'blastoise', ['water'], blastoiseStats);

      final highlights = StatHighlight.between(charizard, blastoise);

      expect(highlights.map((h) => h.stat.key), ['specialAttack', 'defense', 'speed']);
      expect(highlights.first.leaderIndex, 0);
      expect(highlights.first.difference, 24);
      expect(highlights[1].leaderIndex, 1);
    });
  });

  group('PokemonFormat', () {
    test('formata numero, geracao e medidas', () {
      expect(PokemonFormat.dexNumber(6), '#0006');
      expect(PokemonFormat.generation(445), 'GEN IV • SINNOH');
      expect(PokemonFormat.generation(1025), 'GEN IX • PALDEA');
      expect(PokemonFormat.generation(10034), 'FORMA ALTERNATIVA');
      expect(PokemonFormat.height(19), '1,9 m');
      expect(PokemonFormat.weight(950), '95,0 kg');
      expect(PokemonFormat.displayName('mr-mime'), 'Mr-Mime');
      expect(PokemonFormat.multiplier(2), 'x2,0');
      expect(PokemonFormat.multiplier(0.5), 'x0,5');
      expect(PokemonFormat.multiplier(0.25), 'x0,25');
    });
  });
}
