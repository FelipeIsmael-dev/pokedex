import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:pokedex_app/models/comparison.dart';
import 'package:pokedex_app/models/my_pokemon.dart';
import 'package:pokedex_app/models/pokemon_preview.dart';
import 'package:pokedex_app/services/api_service.dart';

void main() {
  group('Serializacao dos modelos', () {
    test('PokemonPreview.fromJson le os dados da busca', () {
      final preview = PokemonPreview.fromJson({
        'pokemonId': 25,
        'name': 'pikachu',
        'height': 4,
        'weight': 60,
        'baseExperience': 112,
        'types': ['electric'],
        'abilities': ['static'],
        'spriteUrl': 'https://example.com/25.png',
        'artworkUrl': 'https://example.com/art/25.png',
        'stats': {
          'hp': 35,
          'attack': 55,
          'defense': 40,
          'specialAttack': 50,
          'specialDefense': 50,
          'speed': 90,
        },
      });

      expect(preview.pokemonId, 25);
      expect(preview.types, ['electric']);
      expect(preview.stats.speed, 90);
      expect(preview.stats.total, 320);
    });

    test('MyPokemon.toJson envia apenas os campos customizados', () {
      final pokemon = MyPokemon.fromJson({
        'id': 1,
        'pokemonId': 25,
        'name': 'pikachu',
        'nickname': 'Faisca',
        'level': 42,
        'notes': 'Bom contra agua',
        'types': ['electric'],
        'stats': {'hp': 35},
        'height': 4,
        'weight': 60,
      });

      expect(pokemon.toJson(), {
        'nickname': 'Faisca',
        'level': 42,
        'notes': 'Bom contra agua',
        'isFavorite': false,
      });
      expect(pokemon.copyWith(level: 50).level, 50);
      expect(pokemon.copyWith(isFavorite: true).isFavorite, isTrue);
    });

    test('PokemonComparison.fromJson marca o maior atributo', () {
      final result = PokemonComparison.fromJson({
        'pokemons': [],
        'comparison': [
          {
            'stat': 'attack',
            'max': 84,
            'values': [
              {'id': 1, 'nickname': 'Faisca', 'value': 55, 'isHighest': false},
              {'id': 2, 'nickname': 'Draco', 'value': 84, 'isHighest': true},
            ],
          },
        ],
        'levelComparison': {
          'max': 77,
          'values': [
            {'id': 1, 'nickname': 'Faisca', 'value': 42, 'isHighest': false},
            {'id': 2, 'nickname': 'Draco', 'value': 77, 'isHighest': true},
          ],
        },
      });

      expect(result.comparison.single.label, 'Attack');
      expect(result.comparison.single.values.last.isHighest, isTrue);
      expect(result.levelComparison.max, 77);
    });
  });

  group('ApiService', () {
    test('converte o erro do backend em ApiException', () async {
      final api = ApiService(
        baseUrl: 'http://localhost:3000',
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({'error': 'Pokemon nao encontrado na PokeAPI.'}),
            404,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      expect(
        () => api.searchPokemon('notapokemon'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Pokemon nao encontrado na PokeAPI.',
          ),
        ),
      );
    });

    test('lista a colecao salva', () async {
      final api = ApiService(
        baseUrl: 'http://localhost:3000',
        client: MockClient((request) async {
          expect(request.url.path, '/api/my-pokemons');
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'pokemonId': 25,
                'name': 'pikachu',
                'nickname': 'Faisca',
                'level': 42,
                'notes': '',
                'types': ['electric'],
                'stats': {'hp': 35},
              }
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final list = await api.fetchMyPokemons();
      expect(list, hasLength(1));
      expect(list.single.nickname, 'Faisca');
      expect(list.single.isFavorite, isFalse);
    });

    test('favorita com PATCH enviando apenas isFavorite', () async {
      final api = ApiService(
        baseUrl: 'http://localhost:3000',
        client: MockClient((request) async {
          expect(request.method, 'PATCH');
          expect(request.url.path, '/api/my-pokemons/7');
          expect(jsonDecode(request.body), {'isFavorite': true});
          return http.Response(
            jsonEncode({
              'id': 7,
              'pokemonId': 25,
              'name': 'pikachu',
              'nickname': 'Faisca',
              'level': 42,
              'isFavorite': true,
              'types': ['electric'],
              'stats': {'hp': 35},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final updated = await api.setFavorite(7, true);
      expect(updated.isFavorite, isTrue);
    });

    test('aceita 204 sem corpo ao soltar um Pokemon', () async {
      final api = ApiService(
        baseUrl: 'http://localhost:3000',
        client: MockClient((request) async {
          expect(request.method, 'DELETE');
          return http.Response('', 204);
        }),
      );

      await api.deletePokemon(1);
    });
  });
}
