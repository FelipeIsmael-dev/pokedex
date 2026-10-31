import 'package:flutter/material.dart';

import '../models/comparison.dart';
import '../models/my_pokemon.dart';
import '../services/api_service.dart';
import '../theme/pokemon_types.dart';
import '../widgets/error_view.dart';
import '../widgets/pokemon_sprite.dart';
import '../widgets/stat_bar.dart';
import '../widgets/type_chip.dart';

/// Screen 4 - side by side comparison of the selected Pokemons, built from
/// GET /api/my-pokemons/compare?ids=1,2
class ComparisonScreen extends StatefulWidget {
  const ComparisonScreen({super.key, required this.api, required this.ids});

  final ApiService api;
  final List<int> ids;

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> {
  PokemonComparison? _result;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.api.compare(widget.ids);
      if (!mounted) return;
      setState(() {
        _result = result;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Central de Comparacao')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ErrorView(message: _error!, onRetry: _load);
    }

    final result = _result!;
    final rows = [result.levelComparison, ...result.comparison];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildHeader(result.pokemons),
        const SizedBox(height: 8),
        for (final row in rows) _buildStatCard(row, result.pokemons),
        const SizedBox(height: 16),
        _buildWinnerCard(result),
      ],
    );
  }

  /// Sprites and names of every Pokemon being compared.
  Widget _buildHeader(List<MyPokemon> pokemons) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            for (final pokemon in pokemons)
              Expanded(
                child: Column(
                  children: [
                    PokemonSprite(url: pokemon.spriteUrl, size: 80),
                    Text(
                      pokemon.nickname,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${pokemon.name} - Nv. ${pokemon.level}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final type in pokemon.types)
                          TypeChip(type: type, dense: true),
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

  /// One stat with a bar per Pokemon; the highest one is highlighted.
  Widget _buildStatCard(ComparisonRow row, List<MyPokemon> pokemons) {
    final scale = row.stat == 'level' ? 100 : 200;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              row.stat == 'level' ? 'Nivel' : row.label,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            for (final value in row.values)
              StatBar(
                label: value.nickname,
                value: value.value,
                max: scale,
                labelWidth: 96,
                highlight: value.isHighest,
                color: _colorFor(value.id, pokemons),
              ),
          ],
        ),
      ),
    );
  }

  Color _colorFor(int id, List<MyPokemon> pokemons) {
    final pokemon = pokemons.firstWhere(
      (p) => p.id == id,
      orElse: () => pokemons.first,
    );
    final type = pokemon.types.isEmpty ? 'normal' : pokemon.types.first;
    return PokemonTypes.colorOf(type);
  }

  /// Counts how many stats each Pokemon leads, as a quick summary.
  Widget _buildWinnerCard(PokemonComparison result) {
    final wins = <int, int>{};
    for (final row in result.comparison) {
      for (final value in row.values) {
        if (value.isHighest) {
          wins[value.id] = (wins[value.id] ?? 0) + 1;
        }
      }
    }

    return Card(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.emoji_events, color: Color(0xFFFAC000)),
                const SizedBox(width: 8),
                Text('Resumo dos status base',
                    style: Theme.of(context).textTheme.titleSmall),
              ],
            ),
            const SizedBox(height: 8),
            for (final pokemon in result.pokemons)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '${pokemon.nickname}: lidera em ${wins[pokemon.id] ?? 0} '
                  'de ${result.comparison.length} atributos '
                  '(total ${pokemon.stats.total})',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
