import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pokedex_app/services/api_service.dart';
import 'package:pokedex_app/state/pokedex_controller.dart';

Map<String, dynamic> speciesJson(int id, String name, List<String> types, List<int> stats) => {
      'pokemonId': id,
      'name': name,
      'height': 17,
      'weight': 905,
      'baseExperience': 240,
      'types': types,
      'abilities': ['blaze', 'solar-power'],
      'spriteUrl': null,
      'artworkUrl': null,
      'stats': {
        'hp': stats[0],
        'attack': stats[1],
        'defense': stats[2],
        'specialAttack': stats[3],
        'specialDefense': stats[4],
        'speed': stats[5],
      },
    };

final _species = {
  'charizard': speciesJson(6, 'charizard', ['fire', 'flying'], [78, 84, 78, 109, 85, 100]),
  'blastoise': speciesJson(9, 'blastoise', ['water'], [79, 83, 100, 85, 105, 78]),
  'garchomp': speciesJson(445, 'garchomp', ['dragon', 'ground'], [108, 130, 95, 80, 85, 102]),
};

class FakeBackend {
  FakeBackend({bool seed = true}) {
    if (seed) {
      _add('charizard', 'Ignis', 78, favorite: true);
      _add('blastoise', 'Hydro', 76);
    }
  }

  final List<Map<String, dynamic>> collection = [];
  final List<String> calls = [];
  int _sequence = 0;

  Map<String, dynamic> _add(String species, String nickname, int level, {bool favorite = false, String notes = ''}) {
    final source = _species[species]!;
    final record = {
      'id': ++_sequence,
      'pokemonId': source['pokemonId'],
      'name': source['name'],
      'nickname': nickname,
      'level': level,
      'notes': notes,
      'isFavorite': favorite,
      'spriteUrl': null,
      'artworkUrl': null,
      'types': source['types'],
      'stats': source['stats'],
      'height': source['height'],
      'weight': source['weight'],
      'createdAt': '2026-12-01T10:00:0${_sequence}Z',
      'updatedAt': '2026-12-01T10:00:0${_sequence}Z',
    };
    collection.insert(0, record);
    return record;
  }

  Map<String, dynamic>? _find(int id) {
    for (final record in collection) {
      if (record['id'] == id) return record;
    }
    return null;
  }

  http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  Future<http.Response> handle(http.Request request) async {
    final segments = request.url.pathSegments;
    calls.add('${request.method} ${request.url.path}');

    if (segments.length == 4 && segments[1] == 'pokemons' && segments[2] == 'search') {
      final species = _species[segments[3]] ??
          _species.values.where((s) => '${s['pokemonId']}' == segments[3]).firstOrNull;
      return species == null ? _json({'error': 'Pokémon não encontrado.'}, 404) : _json(species);
    }

    if (segments.length >= 2 && segments[1] == 'my-pokemons') {
      if (segments.length == 2 && request.method == 'GET') return _json(collection);

      if (segments.length == 2 && request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final species = _species.entries
            .firstWhere((e) => e.key == body['nameOrId'] || '${e.value['pokemonId']}' == body['nameOrId'])
            .key;
        return _json(_add(species, body['nickname'] as String, body['level'] as int, notes: body['notes'] as String), 201);
      }

      if (segments.length == 3 && segments[2] == 'compare') {
        final ids = request.url.queryParameters['ids']!.split(',').map(int.parse).toList();
        final pokemons = ids.map(_find).whereType<Map<String, dynamic>>().toList();
        return _json({
          'pokemons': pokemons,
          'comparison': [
            for (final stat in ['hp', 'attack', 'defense', 'specialAttack', 'specialDefense', 'speed'])
              _row(stat, pokemons, (p) => (p['stats'] as Map)[stat] as int),
          ],
          'levelComparison': _row('level', pokemons, (p) => p['level'] as int),
        });
      }

      final record = _find(int.parse(segments[2]));
      if (record == null) return _json({'error': 'Pokémon não encontrado na coleção.'}, 404);

      switch (request.method) {
        case 'GET':
          return _json(record);
        case 'PUT':
        case 'PATCH':
          record.addAll(jsonDecode(request.body) as Map<String, dynamic>);
          return _json(record);
        case 'DELETE':
          collection.remove(record);
          return http.Response('', 204);
      }
    }

    return _json({'error': 'Rota não encontrada.'}, 404);
  }

  Map<String, dynamic> _row(String stat, List<Map<String, dynamic>> pokemons, int Function(Map<String, dynamic>) read) {
    final max = pokemons.map(read).reduce((a, b) => a > b ? a : b);
    return {
      'stat': stat,
      'max': max,
      'values': [
        for (final p in pokemons)
          {'id': p['id'], 'nickname': p['nickname'], 'value': read(p), 'isHighest': read(p) == max},
      ],
    };
  }

  PokedexController controller() => PokedexController(
        ApiService(baseUrl: 'http://test', client: MockClient(handle)),
      );
}
