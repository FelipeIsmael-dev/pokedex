import 'package:flutter/material.dart';

import '../models/my_pokemon.dart';
import '../services/api_service.dart';
import '../theme/pokemon_types.dart';
import '../widgets/error_view.dart';
import '../widgets/pokemon_sprite.dart';
import '../widgets/type_chip.dart';
import 'comparison_screen.dart';
import 'pokemon_detail_screen.dart';

/// Screen 1 - lists the saved collection (read), deletes entries and
/// selects which Pokemons go to the comparison screen.
class MyPokedexScreen extends StatefulWidget {
  const MyPokedexScreen({super.key, required this.api});

  final ApiService api;

  @override
  State<MyPokedexScreen> createState() => MyPokedexScreenState();
}

class MyPokedexScreenState extends State<MyPokedexScreen> {
  final _searchController = TextEditingController();

  List<MyPokemon> _all = [];
  final Set<int> _selected = {};
  String? _typeFilter;
  String _query = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pokemons = await widget.api.fetchMyPokemons();
      if (!mounted) return;
      setState(() {
        _all = pokemons;
        // Drop selections that no longer exist.
        _selected.removeWhere((id) => !pokemons.any((p) => p.id == id));
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  /// Applies the nickname/name search and the type filter.
  List<MyPokemon> get _filtered {
    final q = _query.trim().toLowerCase();
    return _all.where((p) {
      final matchesQuery = q.isEmpty ||
          p.nickname.toLowerCase().contains(q) ||
          p.name.toLowerCase().contains(q);
      final matchesType =
          _typeFilter == null || p.types.contains(_typeFilter);
      return matchesQuery && matchesType;
    }).toList();
  }

  /// Only the types actually present in the collection are offered.
  List<String> get _availableTypes {
    final types = <String>{};
    for (final p in _all) {
      types.addAll(p.types);
    }
    final sorted = PokemonTypes.quickFilters
        .where(types.contains)
        .toList();
    return sorted;
  }

  Future<void> _confirmDelete(MyPokemon pokemon) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
        title: const Text('Remover da colecao?'),
        content: Text(
          '${pokemon.nickname} (${pokemon.name}) sera removido '
          'definitivamente da sua Pokedex.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await widget.api.deletePokemon(pokemon.id);
      if (!mounted) return;
      setState(() {
        _all.removeWhere((p) => p.id == pokemon.id);
        _selected.remove(pokemon.id);
      });
      _snack('${pokemon.nickname} foi liberado.');
    } on ApiException catch (e) {
      _snack(e.message, error: true);
    }
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.redAccent : null,
      ),
    );
  }

  Future<void> _openDetail(MyPokemon pokemon) async {
    final updated = await Navigator.of(context).push<MyPokemon>(
      MaterialPageRoute(
        builder: (_) => PokemonDetailScreen(api: widget.api, pokemon: pokemon),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      final index = _all.indexWhere((p) => p.id == updated.id);
      if (index >= 0) _all[index] = updated;
    });
  }

  void _openComparison() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ComparisonScreen(
          api: widget.api,
          ids: _selected.toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Minha Pokedex'),
        actions: [
          IconButton(
            tooltip: 'Recarregar',
            onPressed: _loading ? null : reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: _selected.length >= 2
          ? FloatingActionButton.extended(
              onPressed: _openComparison,
              icon: const Icon(Icons.compare_arrows),
              label: Text('Comparar (${_selected.length})'),
            )
          : null,
      body: Column(
        children: [
          _buildFilters(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    final types = _availableTypes;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Buscar por apelido ou nome...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
            if (types.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: const Text('Todos'),
                        selected: _typeFilter == null,
                        onSelected: (_) => setState(() => _typeFilter = null),
                      ),
                    ),
                    for (final type in types)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text(PokemonTypes.labelOf(type)),
                          selected: _typeFilter == type,
                          selectedColor:
                              PokemonTypes.colorOf(type).withValues(alpha: 0.3),
                          onSelected: (selected) => setState(
                            () => _typeFilter = selected ? type : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (_selected.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Text(
                      '${_selected.length} selecionado(s) para comparar',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => setState(_selected.clear),
                      child: const Text('Limpar'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ErrorView(message: _error!, onRetry: reload);
    }
    if (_all.isEmpty) {
      return const _EmptyState(
        icon: Icons.catching_pokemon,
        title: 'Sua colecao esta vazia',
        subtitle: 'Use a aba "Buscar e Capturar" para adicionar Pokemons.',
      );
    }

    final items = _filtered;
    if (items.isEmpty) {
      return const _EmptyState(
        icon: Icons.filter_alt_off_outlined,
        title: 'Nenhum resultado',
        subtitle: 'Nenhum Pokemon salvo corresponde ao filtro atual.',
      );
    }

    return RefreshIndicator(
      onRefresh: reload,
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 260,
          mainAxisExtent: 232,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final pokemon = items[index];
          return _PokemonCard(
            pokemon: pokemon,
            selected: _selected.contains(pokemon.id),
            onTap: () => _openDetail(pokemon),
            onDelete: () => _confirmDelete(pokemon),
            onSelectedChanged: (value) => setState(() {
              if (value) {
                _selected.add(pokemon.id);
              } else {
                _selected.remove(pokemon.id);
              }
            }),
          );
        },
      ),
    );
  }
}

class _PokemonCard extends StatelessWidget {
  const _PokemonCard({
    required this.pokemon,
    required this.selected,
    required this.onTap,
    required this.onDelete,
    required this.onSelectedChanged,
  });

  final MyPokemon pokemon;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final ValueChanged<bool> onSelectedChanged;

  @override
  Widget build(BuildContext context) {
    final primaryType =
        pokemon.types.isEmpty ? 'normal' : pokemon.types.first;
    final accent = PokemonTypes.colorOf(primaryType);

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? accent : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                Container(
                  height: 96,
                  color: accent.withValues(alpha: 0.18),
                  alignment: Alignment.center,
                  child: PokemonSprite(url: pokemon.spriteUrl, size: 84),
                ),
                Positioned(
                  top: -4,
                  left: -4,
                  child: Checkbox(
                    value: selected,
                    onChanged: (value) => onSelectedChanged(value ?? false),
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: IconButton(
                    tooltip: 'Remover da colecao',
                    icon: const Icon(Icons.delete_outline),
                    color: Colors.redAccent,
                    onPressed: onDelete,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pokemon.nickname,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${pokemon.name}  #${pokemon.pokemonId}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Nv. ${pokemon.level}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 2,
                          children: [
                            for (final type in pokemon.types)
                              TypeChip(type: type, dense: true),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Colors.grey),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
