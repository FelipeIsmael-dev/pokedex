import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/capture_request.dart';
import '../models/comparison.dart';
import '../models/my_pokemon.dart';
import '../models/pokemon_preview.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  ApiService({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const Duration _timeout = Duration(seconds: 15);
  static const Map<String, String> _jsonHeaders = {'Content-Type': 'application/json'};

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$_baseUrl$path').replace(queryParameters: query);

  dynamic _decode(http.Response response) {
    final body = response.body.isEmpty ? '{}' : response.body;
    dynamic json;
    try {
      json = jsonDecode(body);
    } catch (_) {
      throw ApiException(
        'Resposta inválida do servidor (status ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json;
    }

    final message = json is Map<String, dynamic> && json['error'] is String
        ? json['error'] as String
        : 'Erro ${response.statusCode} ao chamar o servidor.';
    throw ApiException(message, statusCode: response.statusCode);
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('Tempo esgotado ao falar com o backend.');
    } catch (_) {
      throw ApiException(
        'Não foi possível conectar ao backend em $_baseUrl. '
        'Verifique se o servidor está rodando.',
      );
    }
  }

  Future<PokemonPreview> searchPokemon(String nameOrId) {
    return _guard(() async {
      final response = await _client
          .get(_uri('/api/pokemons/search/${Uri.encodeComponent(nameOrId.trim())}'))
          .timeout(_timeout);
      return PokemonPreview.fromJson(_decode(response) as Map<String, dynamic>);
    });
  }

  Future<List<MyPokemon>> fetchMyPokemons() {
    return _guard(() async {
      final response = await _client.get(_uri('/api/my-pokemons')).timeout(_timeout);
      final list = _decode(response) as List<dynamic>;
      return list
          .map((e) => MyPokemon.fromJson(e as Map<String, dynamic>))
          .toList();
    });
  }

  Future<MyPokemon> capturePokemon(CaptureRequest request) {
    return _guard(() async {
      final response = await _client
          .post(
            _uri('/api/my-pokemons'),
            headers: _jsonHeaders,
            body: jsonEncode(request.toJson()),
          )
          .timeout(_timeout);
      return MyPokemon.fromJson(_decode(response) as Map<String, dynamic>);
    });
  }

  Future<MyPokemon> updatePokemon(
    int id, {
    required String nickname,
    required int level,
    required String notes,
    required bool isFavorite,
  }) {
    return _guard(() async {
      final response = await _client
          .put(
            _uri('/api/my-pokemons/$id'),
            headers: _jsonHeaders,
            body: jsonEncode({
              'nickname': nickname,
              'level': level,
              'notes': notes,
              'isFavorite': isFavorite,
            }),
          )
          .timeout(_timeout);
      return MyPokemon.fromJson(_decode(response) as Map<String, dynamic>);
    });
  }

  Future<MyPokemon> setFavorite(int id, bool isFavorite) {
    return _guard(() async {
      final response = await _client
          .patch(
            _uri('/api/my-pokemons/$id'),
            headers: _jsonHeaders,
            body: jsonEncode({'isFavorite': isFavorite}),
          )
          .timeout(_timeout);
      return MyPokemon.fromJson(_decode(response) as Map<String, dynamic>);
    });
  }

  Future<void> deletePokemon(int id) {
    return _guard(() async {
      final response =
          await _client.delete(_uri('/api/my-pokemons/$id')).timeout(_timeout);
      _decode(response);
    });
  }

  Future<PokemonComparison> compare(List<int> ids) {
    return _guard(() async {
      final response = await _client
          .get(_uri('/api/my-pokemons/compare', {'ids': ids.join(',')}))
          .timeout(_timeout);
      return PokemonComparison.fromJson(_decode(response) as Map<String, dynamic>);
    });
  }
}
