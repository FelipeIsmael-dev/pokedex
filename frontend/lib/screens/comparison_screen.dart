import 'package:flutter/material.dart';

import '../models/comparison.dart';
import '../models/my_pokemon.dart';
import '../services/api_service.dart';
import '../state/pokedex_controller.dart';
import '../theme/app_theme.dart';
import '../theme/pokemon_types.dart';
import '../theme/stat_styles.dart';
import '../utils/comparison_insights.dart';
import '../utils/pokemon_format.dart';
import '../widgets/app_header.dart';
import '../widgets/badges.dart';
import '../widgets/feedback.dart';
import '../widgets/pokemon_sprite.dart';
import '../widgets/stat_bar.dart';
import '../widgets/surface_card.dart';
import '../widgets/type_chip.dart';

const _slotColors = [
  AppColors.brand,
  AppColors.blue,
  Color(0xFF16A34A),
  Color(0xFFF59E0B),
  Color(0xFF9333EA),
  Color(0xFF0D9488),
];

Color _slotColor(int index) => _slotColors[index % _slotColors.length];

class ComparisonScreen extends StatefulWidget {
  const ComparisonScreen({super.key, required this.controller, required this.onChangeSelection});

  final PokedexController controller;
  final VoidCallback onChangeSelection;

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> {
  PokemonComparison? _result;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ids = widget.controller.selection;
    if (ids.length < 2) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.controller.api.compare(ids);
      if (!mounted) return;
      setState(() => _result = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enough = widget.controller.selection.length >= 2;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        const BrandHeader(),
        const SizedBox(height: 10),
        const Align(
          alignment: Alignment.centerLeft,
          child: Pill(
            label: 'Batalha & Matchup',
            uppercase: true,
            background: AppColors.blueSoft,
            foreground: AppColors.navy,
            fontSize: 9.5,
          ),
        ),
        const SizedBox(height: 8),
        Text('Central de Comparação', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 2),
        const Text(
          'Análise de métricas e vantagens táticas',
          style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 16),
        if (!enough)
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: EmptyState(
              icon: Icons.compare_arrows_rounded,
              title: 'Selecione Pokémon para comparar',
              message: 'Marque de 2 a ${PokedexController.maxComparison} Pokémon na sua Pokédex para analisar o confronto.',
              actionLabel: 'Escolher na Pokédex',
              onAction: widget.onChangeSelection,
            ),
          )
        else if (_loading && _result == null)
          const Padding(
            padding: EdgeInsets.only(top: 64),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: ErrorView(message: _error!, onRetry: _load),
          )
        else if (_result != null)
          ..._buildResult(_result!),
      ],
    );
  }

  List<Widget> _buildResult(PokemonComparison result) {
    final pokemons = result.pokemons;
    if (pokemons.length == 2) {
      final first = pokemons[0];
      final second = pokemons[1];
      return [
        _VersusHeader(first: first, second: second, onChange: widget.onChangeSelection),
        const SizedBox(height: 14),
        _ElementalCard(first: first, second: second),
        const SizedBox(height: 14),
        _DuelStatsCard(first: first, second: second),
        const SizedBox(height: 20),
        _TacticalHighlights(first: first, second: second),
      ];
    }

    return [
      _GroupHeader(pokemons: pokemons, onChange: widget.onChangeSelection),
      const SizedBox(height: 14),
      _GroupStatsCard(result: result),
    ];
  }
}

class _VersusHeader extends StatelessWidget {
  const _VersusHeader({required this.first, required this.second, required this.onChange});

  final MyPokemon first;
  final MyPokemon second;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Row(
          children: [
            Expanded(child: _ContenderCard(pokemon: first, onChange: onChange)),
            const SizedBox(width: 12),
            Expanded(child: _ContenderCard(pokemon: second, onChange: onChange)),
          ],
        ),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.navy,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.background, width: 3),
          ),
          alignment: Alignment.center,
          child: const Text(
            'VS',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11),
          ),
        ),
      ],
    );
  }
}

class _ContenderCard extends StatelessWidget {
  const _ContenderCard({required this.pokemon, required this.onChange});

  final MyPokemon pokemon;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                PokemonFormat.dexNumber(pokemon.pokemonId),
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted),
              ),
              const Spacer(),
              LevelBadge(level: pokemon.level, light: true),
            ],
          ),
          const SizedBox(height: 8),
          SpriteStage(
            url: pokemon.spriteUrl,
            color: PokemonTypes.primaryColorOf(pokemon.types),
            height: 86,
            spriteSize: 80,
            radius: 12,
          ),
          const SizedBox(height: 8),
          Text(
            PokemonFormat.displayName(pokemon.name),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          Text(
            '"${pokemon.nickname}"',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
          const SizedBox(height: 6),
          TypeChips(types: pokemon.types, dense: true, alignment: WrapAlignment.center),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.blueSoft,
                foregroundColor: AppColors.blue,
                minimumSize: const Size(0, 32),
                padding: EdgeInsets.zero,
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              onPressed: onChange,
              icon: const Icon(Icons.swap_horiz_rounded, size: 16),
              label: const Text('Trocar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ElementalCard extends StatelessWidget {
  const _ElementalCard({required this.first, required this.second});

  final MyPokemon first;
  final MyPokemon second;

  @override
  Widget build(BuildContext context) {
    final advantage = ElementalAdvantage.between(first, second);
    final favoredIndex = advantage.favoredIndex;
    final favored = favoredIndex == null ? null : (favoredIndex == 0 ? first : second);
    final opponent = favoredIndex == null ? null : (favoredIndex == 0 ? second : first);
    final attack = advantage.favoredAttack;
    final counter = advantage.opposingAttack;

    final String headline;
    final String detail;
    if (favored == null || attack == null || counter == null || opponent == null) {
      headline = 'Matchup equilibrado';
      detail = 'Nenhum dos dois tem vantagem de tipo neste confronto.';
    } else {
      headline = '${PokemonFormat.displayName(favored.name)} tem Vantagem Elemental';
      final attackLabel = PokemonTypes.labelOf(attack.attackType ?? 'normal');
      final targetLabel = opponent.types.map(PokemonTypes.labelOf).join('/');
      detail = attack.multiplier > 1
          ? '(Super efetivo ${PokemonFormat.multiplier(attack.multiplier).substring(1)}x: $attackLabel contra $targetLabel)'
          : '(Os golpes de ${PokemonTypes.labelOf(counter.attackType ?? 'normal')} são pouco efetivos contra ${favored.types.map(PokemonTypes.labelOf).join('/')})';
    }

    return SurfaceCard(
      color: const Color(0xFFF7F9FF),
      borderColor: const Color(0xFFD5E2FF),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: AppColors.blueSoft, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.shield_outlined, color: AppColors.blue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'VANTAGEM ELEMENTAL',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: AppColors.blue,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    if (favoredIndex != null)
                      Pill(
                        label: 'Slot ${favoredIndex == 0 ? 'A' : 'B'} Favorecido',
                        background: AppColors.greenSoft,
                        foreground: AppColors.green,
                        fontSize: 9.5,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '$headline ', style: const TextStyle(fontWeight: FontWeight.w800)),
                      TextSpan(text: detail, style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                  style: const TextStyle(fontSize: 13, height: 1.35),
                ),
                if (attack != null && counter != null) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Pill(
                        label: '${PokemonFormat.multiplier(attack.multiplier)} Efetividade Ofensiva',
                        icon: Icons.bolt_rounded,
                        background: AppColors.greenSoft,
                        foreground: AppColors.green,
                      ),
                      if (opponent != null && favored != null && opponent.types.isNotEmpty)
                        _defenseChip(opponent.types.first, favored.types),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _defenseChip(String attackType, List<String> defenderTypes) {
  final multiplier = TypeChart.multiplier(attackType, defenderTypes);
  final type = PokemonTypes.labelOf(attackType);
  final description = multiplier < 1
      ? 'Resistência a $type'
      : multiplier > 1
          ? 'Fraqueza a $type'
          : 'Dano neutro de $type';

  return Pill(
    label: '${PokemonFormat.multiplier(multiplier)} $description',
    icon: Icons.shield_rounded,
    background: AppColors.blueSoft,
    foreground: AppColors.blue,
  );
}

class _DuelStatsCard extends StatelessWidget {
  const _DuelStatsCard({required this.first, required this.second});

  final MyPokemon first;
  final MyPokemon second;

  static const _scale = 200.0;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Atributos Base', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              ),
              _Legend(label: first.nickname, color: _slotColor(0)),
              const SizedBox(width: 10),
              _Legend(label: second.nickname, color: _slotColor(1)),
            ],
          ),
          const Text(
            'Comparativo direto de estatísticas',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          for (final stat in StatStyles.all)
            _DuelRow(
              label: stat.short,
              left: stat.valueOf(first.stats),
              right: stat.valueOf(second.stats),
              scale: _scale,
            ),
          _DuelRow(label: 'NÍVEL', left: first.level, right: second.level, scale: 100),
        ],
      ),
    );
  }
}

class _DuelRow extends StatelessWidget {
  const _DuelRow({required this.label, required this.left, required this.right, required this.scale});

  final String label;
  final int left;
  final int right;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final diff = (left - right).abs();
    final leftWins = left > right;
    final rightWins = right > left;

    final diffSpan = TextSpan(
      text: ' (+$diff $label)',
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.green),
    );

    TextStyle valueStyle(bool wins, Color color) => TextStyle(
          fontSize: 13,
          fontWeight: wins ? FontWeight.w900 : FontWeight.w600,
          color: wins ? color : AppColors.ink,
        );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted),
              ),
              const Spacer(),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '$left', style: valueStyle(leftWins, _slotColor(0))),
                    if (leftWins) diffSpan,
                    const TextSpan(text: '  vs  ', style: TextStyle(fontSize: 11, color: AppColors.subtle)),
                    TextSpan(text: '$right', style: valueStyle(rightWins, _slotColor(1))),
                    if (rightWins) diffSpan,
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: ProgressTrack(
                  fraction: left / scale,
                  color: _slotColor(0).withValues(alpha: leftWins || diff == 0 ? 1 : 0.45),
                  reverse: true,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: ProgressTrack(
                  fraction: right / scale,
                  color: _slotColor(1).withValues(alpha: rightWins || diff == 0 ? 1 : 0.45),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TacticalHighlights extends StatelessWidget {
  const _TacticalHighlights({required this.first, required this.second});

  final MyPokemon first;
  final MyPokemon second;

  @override
  Widget build(BuildContext context) {
    final highlights = StatHighlight.between(first, second);
    final names = [PokemonFormat.displayName(first.name), PokemonFormat.displayName(second.name)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Destaques Táticos', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        if (highlights.isEmpty)
          const SurfaceCard(
            child: Text(
              'Os atributos base dos dois são idênticos.',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
        for (final highlight in highlights)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SurfaceCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: highlight.stat.color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(highlight.stat.icon, color: highlight.stat.color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                            children: [
                              TextSpan(text: '${names[highlight.leaderIndex]} tem '),
                              TextSpan(
                                text: '+${highlight.difference} de ${highlight.stat.name}',
                                style: TextStyle(color: highlight.stat.color, fontWeight: FontWeight.w900),
                              ),
                              TextSpan(text: ' que ${names[1 - highlight.leaderIndex]}'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          highlight.stat.insight,
                          style: const TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.pokemons, required this.onChange});

  final List<MyPokemon> pokemons;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: pokemons.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final pokemon = pokemons[index];
              return SizedBox(
                width: 112,
                child: SurfaceCard(
                  padding: const EdgeInsets.all(8),
                  borderColor: _slotColor(index),
                  borderWidth: 1.5,
                  child: Column(
                    children: [
                      PokemonSprite(url: pokemon.spriteUrl, size: 60),
                      Text(
                        pokemon.nickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                      LevelBadge(level: pokemon.level, light: true),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onChange,
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: const Text('Alterar seleção'),
          ),
        ),
      ],
    );
  }
}

class _GroupStatsCard extends StatelessWidget {
  const _GroupStatsCard({required this.result});

  final PokemonComparison result;

  @override
  Widget build(BuildContext context) {
    final indexById = {
      for (var i = 0; i < result.pokemons.length; i++) result.pokemons[i].id: i,
    };
    final rows = [...result.comparison, result.levelComparison];

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Atributos Base', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          for (final row in rows) ...[
            const SizedBox(height: 12),
            Text(
              row.stat == 'level' ? 'NÍVEL' : StatStyles.of(row.stat).short,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted),
            ),
            const SizedBox(height: 4),
            for (final value in row.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(
                      width: 84,
                      child: Text(
                        value.nickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: value.isHighest ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ProgressTrack(
                        fraction: value.value / (row.stat == 'level' ? 100 : 200),
                        color: _slotColor(indexById[value.id] ?? 0),
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (value.isHighest)
                            const Icon(Icons.emoji_events_rounded, size: 14, color: AppColors.amber),
                          Text(
                            ' ${value.value}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 70),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
