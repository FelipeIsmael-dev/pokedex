import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/capture_request.dart';
import '../models/comparison.dart';
import '../models/my_pokemon.dart';
import '../models/pokemon_preview.dart';

/// Thrown for every failure the UI should show as a message.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Single entry point for every call to our own backend (the BFF).
/// The app never talks to the PokeAPI directly.
class ApiService {
  ApiService({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const Duration _timeout = Duration(seconds: 15);

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$_baseUrl$path').replace(queryParameters: query);

  /// Decodes the body and turns any non-2xx answer into an [ApiException].
  dynamic _decode(http.Response response) {
    final body = response.body.isEmpty ? '{}' : response.body;
    dynamic json;
    try {
      json = jsonDecode(body);
    } catch (_) {
      throw ApiException(
        'Resposta invalida do servidor (status ${response.statusCode}).',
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
        'Nao foi possivel conectar ao backend em $_baseUrl. '
        'Verifique se o servidor esta rodando.',
      );
    }
  }

  /// GET /api/pokemons/search/:nameOrId
  Future<PokemonPreview> searchPokemon(String nameOrId) {
    return _guard(() async {
      final response = await _client
          .get(_uri('/api/pokemons/search/${Uri.encodeComponent(nameOrId.trim())}'))
          .timeout(_timeout);
      return PokemonPreview.fromJson(_decode(response) as Map<String, dynamic>);
    });
  }

  /// GET /api/my-pokemons
  Future<List<MyPokemon>> fetchMyPokemons() {
    return _guard(() async {
      final response = await _client.get(_uri('/api/my-pokemons')).timeout(_timeout);
      final list = _decode(response) as List<dynamic>;
      return list
          .map((e) => MyPokemon.fromJson(e as Map<String, dynamic>))
          .toList();
    });
  }

  /// POST /api/my-pokemons
  Future<MyPokemon> capturePokemon(CaptureRequest request) {
    return _guard(() async {
      final response = await _client
          .post(
            _uri('/api/my-pokemons'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(request.toJson()),
          )
          .timeout(_timeout);
      return MyPokemon.fromJson(_decode(response) as Map<String, dynamic>);
    });
  }

  /// PUT /api/my-pokemons/:id
  Future<MyPokemon> updatePokemon(
    int id, {
    required String nickname,
    required int level,
    required String notes,
  }) {
    return _guard(() async {
      final response = await _client
          .put(
            _uri('/api/my-pokemons/$id'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'nickname': nickname,
              'level': level,
              'notes': notes,
            }),
          )
          .timeout(_timeout);
      return MyPokemon.fromJson(_decode(response) as Map<String, dynamic>);
    });
  }

  /// DELETE /api/my-pokemons/:id
  Future<void> deletePokemon(int id) {
    return _guard(() async {
      final response =
          await _client.delete(_uri('/api/my-pokemons/$id')).timeout(_timeout);
      _decode(response);
    });
  }

  /// GET /api/my-pokemons/compare?ids=1,2
  Future<PokemonComparison> compare(List<int> ids) {
    return _guard(() async {
      final response = await _client
          .get(_uri('/api/my-pokemons/compare', {'ids': ids.join(',')}))
          .timeout(_timeout);
      return PokemonComparison.fromJson(_decode(response) as Map<String, dynamic>);
    });
  }
}
