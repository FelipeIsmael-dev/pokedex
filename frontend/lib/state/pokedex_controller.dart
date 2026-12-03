import 'package:flutter/foundation.dart';

import '../models/capture_request.dart';
import '../models/my_pokemon.dart';
import '../services/api_service.dart';

enum PokedexSort { recent, favorites, level, name }

class PokedexController extends ChangeNotifier {
  PokedexController(this.api);

  static const maxComparison = 6;

  final ApiService api;

  List<MyPokemon> _pokemons = const [];
  final List<int> _selection = [];
  int? _focusedId;
  bool _loading = false;
  bool _loaded = false;
  String? _error;
  PokedexSort sort = PokedexSort.recent;
  bool onlyFavorites = false;

  List<MyPokemon> get pokemons => _pokemons;
  List<int> get selection => List.unmodifiable(_selection);
  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;
  MyPokemon? get focused => byId(_focusedId);

  List<MyPokemon> get selectedPokemons =>
      _selection.map(byId).whereType<MyPokemon>().toList(growable: false);

  MyPokemon? byId(int? id) {
    if (id == null) return null;
    for (final pokemon in _pokemons) {
      if (pokemon.id == id) return pokemon;
    }
    return null;
  }

  bool isSelected(int id) => _selection.contains(id);

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _pokemons = await api.fetchMyPokemons();
      _selection.removeWhere((id) => byId(id) == null);
      if (byId(_focusedId) == null) _focusedId = null;
      _loaded = true;
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  bool toggleSelection(int id) {
    if (_selection.remove(id)) {
      notifyListeners();
      return true;
    }
    if (_selection.length >= maxComparison) return false;
    _selection.add(id);
    notifyListeners();
    return true;
  }

  void clearSelection() {
    _selection.clear();
    notifyListeners();
  }

  void focus(int id) {
    _focusedId = id;
    notifyListeners();
  }

  void updateFilters({PokedexSort? sort, bool? onlyFavorites}) {
    this.sort = sort ?? this.sort;
    this.onlyFavorites = onlyFavorites ?? this.onlyFavorites;
    notifyListeners();
  }

  Future<MyPokemon> capture(CaptureRequest request) async {
    final saved = await api.capturePokemon(request);
    _pokemons = [saved, ..._pokemons];
    notifyListeners();
    return saved;
  }

  Future<MyPokemon> save(MyPokemon pokemon) async {
    final updated = await api.updatePokemon(
      pokemon.id,
      nickname: pokemon.nickname,
      level: pokemon.level,
      notes: pokemon.notes,
      isFavorite: pokemon.isFavorite,
    );
    _replace(updated);
    return updated;
  }

  Future<void> toggleFavorite(MyPokemon pokemon) async {
    final optimistic = pokemon.copyWith(isFavorite: !pokemon.isFavorite);
    _replace(optimistic);
    try {
      _replace(await api.setFavorite(pokemon.id, optimistic.isFavorite));
    } on ApiException {
      _replace(pokemon);
      rethrow;
    }
  }

  Future<void> release(MyPokemon pokemon) async {
    await api.deletePokemon(pokemon.id);
    _pokemons = _pokemons.where((p) => p.id != pokemon.id).toList(growable: false);
    _selection.remove(pokemon.id);
    if (_focusedId == pokemon.id) _focusedId = null;
    notifyListeners();
  }

  void _replace(MyPokemon pokemon) {
    _pokemons = [
      for (final current in _pokemons) current.id == pokemon.id ? pokemon : current,
    ];
    notifyListeners();
  }
}
