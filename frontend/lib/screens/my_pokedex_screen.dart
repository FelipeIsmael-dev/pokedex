import 'package:flutter/material.dart';

import '../models/my_pokemon.dart';
import '../services/api_service.dart';
import '../state/pokedex_controller.dart';
import '../theme/app_theme.dart';
import '../theme/pokemon_types.dart';
import '../utils/pokemon_format.dart';
import '../widgets/app_header.dart';
import '../widgets/badges.dart';
import '../widgets/feedback.dart';
import '../widgets/pokemon_sprite.dart';
import '../widgets/release_dialog.dart';
import '../widgets/type_chip.dart';

class MyPokedexScreen extends StatefulWidget {
  const MyPokedexScreen({
    super.key,
    required this.controller,
    required this.onOpenDetails,
    required this.onAdd,
    required this.onCompare,
  });

  final PokedexController controller;
  final ValueChanged<int> onOpenDetails;
  final VoidCallback onAdd;
  final VoidCallback onCompare;

  @override
  State<MyPokedexScreen> createState() => _MyPokedexScreenState();
}

class _MyPokedexScreenState extends State<MyPokedexScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _typeFilter;

  PokedexController get _controller => widget.controller;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MyPokemon> _visible() {
    final query = _query.trim().toLowerCase();
    final items = _controller.pokemons.where((pokemon) {
      final matchesQuery =
          query.isEmpty ||
          pokemon.nickname.toLowerCase().contains(query) ||
          pokemon.name.toLowerCase().contains(query);
      final matchesType =
          _typeFilter == null || pokemon.types.contains(_typeFilter);
      final matchesFavorite = !_controller.onlyFavorites || pokemon.isFavorite;
      return matchesQuery && matchesType && matchesFavorite;
    }).toList();

    switch (_controller.sort) {
      case PokedexSort.recent:
        break;
      case PokedexSort.favorites:
        items.sort(
          (a, b) => (b.isFavorite ? 1 : 0).compareTo(a.isFavorite ? 1 : 0),
        );
      case PokedexSort.level:
        items.sort((a, b) => b.level.compareTo(a.level));
      case PokedexSort.name:
        items.sort((a, b) => a.name.compareTo(b.name));
    }
    return items;
  }

  List<String> _availableTypes() {
    final present = {
      for (final pokemon in _controller.pokemons) ...pokemon.types,
    };
    return [
      ...PokemonTypes.order.where(present.contains),
      ...present.where((type) => !PokemonTypes.order.contains(type)),
    ];
  }

  void _toggleSelection(MyPokemon pokemon) {
    if (!_controller.toggleSelection(pokemon.id)) {
      showAppSnack(
        context,
        'Compare no máximo ${PokedexController.maxComparison} Pokémon por vez.',
      );
    }
  }

  Future<void> _toggleFavorite(MyPokemon pokemon) async {
    try {
      await _controller.toggleFavorite(pokemon);
    } on ApiException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    }
  }

  Future<void> _release(MyPokemon pokemon) async {
    if (!await confirmRelease(context, pokemon)) return;
    try {
      await _controller.release(pokemon);
      if (mounted) showAppSnack(context, '${pokemon.nickname} foi solto.');
    } on ApiException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    }
  }

  Future<void> _openFilters() {
    return showModalBottomSheet<void>(
      context: context,
      builder: (context) => _FilterSheet(controller: _controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final selection = _controller.selection;
        return Stack(
          children: [
            RefreshIndicator(
              onRefresh: _controller.load,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: _buildHeader(selection.length),
                    ),
                  ),
                  ..._buildContent(),
                  SliverToBoxAdapter(
                    child: SizedBox(height: selection.isEmpty ? 24 : 96),
                  ),
                ],
              ),
            ),
            if (selection.isNotEmpty)
              Positioned(
                left: 16,
                right: 16,
                bottom: 12,
                child: _SelectionBar(
                  count: selection.length,
                  onCompare: selection.length >= 2 ? widget.onCompare : null,
                  onClear: _controller.clearSelection,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(int selectedCount) {
    final count = _controller.pokemons.length;
    final types = _availableTypes();
    final hasFilters =
        _controller.onlyFavorites || _controller.sort != PokedexSort.recent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BrandHeader(
          action: IconButton(
            tooltip: 'Ordenar e filtrar',
            onPressed: _openFilters,
            icon: Badge(
              isLabelVisible: hasFilters,
              backgroundColor: AppColors.brand,
              smallSize: 8,
              child: const Icon(Icons.tune_rounded),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text('Minha Pokédex', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 4),
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: AppColors.green,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count ${count == 1 ? 'Pokémon salvo' : 'Pokémon salvos'}',
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const Spacer(),
            if (selectedCount > 0)
              Pill(
                label: '$selectedCount Comp.',
                icon: Icons.compare_arrows_rounded,
                background: AppColors.blueSoft,
                foreground: AppColors.blue,
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar por nome ou apelido...',
                  fillColor: AppColors.surface,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.field),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Limpar busca',
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            RoundIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Capturar novo Pokémon',
              onPressed: widget.onAdd,
              background: AppColors.brand,
              foreground: Colors.white,
              size: 48,
            ),
          ],
        ),
        if (types.isNotEmpty) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _TypeFilterChip(
                  label: 'Todos',
                  icon: Icons.grid_view_rounded,
                  selected: _typeFilter == null,
                  onTap: () => setState(() => _typeFilter = null),
                ),
                for (final type in types)
                  _TypeFilterChip(
                    label: PokemonTypes.labelOf(type),
                    icon: PokemonTypes.iconOf(type),
                    iconColor: PokemonTypes.colorOf(type),
                    selected: _typeFilter == type,
                    onTap: () => setState(
                      () => _typeFilter = _typeFilter == type ? null : type,
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
      ],
    );
  }

  List<Widget> _buildContent() {
    if (!_controller.loaded && _controller.loading) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_controller.error != null && _controller.pokemons.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorView(
            message: _controller.error!,
            onRetry: _controller.load,
          ),
        ),
      ];
    }
    if (_controller.pokemons.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.catching_pokemon,
            title: 'Sua Pokédex está vazia',
            message:
                'Busque um Pokémon pelo nome ou número oficial e capture o primeiro.',
            actionLabel: 'Capturar Pokémon',
            onAction: widget.onAdd,
          ),
        ),
      ];
    }

    final items = _visible();
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    if (items.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.filter_alt_off_rounded,
            title: 'Nenhum resultado',
            message:
                'Nenhum Pokémon da coleção corresponde aos filtros atuais.',
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisExtent: 150 + 108 * textScale,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final pokemon = items[index];
            return PokemonGridCard(
              pokemon: pokemon,
              selected: _controller.isSelected(pokemon.id),
              onOpen: () => widget.onOpenDetails(pokemon.id),
              onToggleSelection: () => _toggleSelection(pokemon),
              onToggleFavorite: () => _toggleFavorite(pokemon),
              onRelease: () => _release(pokemon),
            );
          },
        ),
      ),
    ];
  }
}

class PokemonGridCard extends StatelessWidget {
  const PokemonGridCard({
    super.key,
    required this.pokemon,
    required this.selected,
    required this.onOpen,
    required this.onToggleSelection,
    required this.onToggleFavorite,
    required this.onRelease,
  });

  final MyPokemon pokemon;
  final bool selected;
  final VoidCallback onOpen;
  final VoidCallback onToggleSelection;
  final VoidCallback onToggleFavorite;
  final VoidCallback onRelease;

  @override
  Widget build(BuildContext context) {
    final accent = PokemonTypes.primaryColorOf(pokemon.types);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: selected ? AppColors.blueSoft : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: selected ? AppColors.blue : AppColors.border,
          width: selected ? 1.6 : 1,
        ),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: onOpen,
          onLongPress: onToggleSelection,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      SpriteStage(
                        url: pokemon.spriteUrl,
                        color: accent,
                        height: null,
                        spriteSize: 96,
                        radius: 14,
                      ),
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Row(
                          children: [
                            _SelectionDot(
                              selected: selected,
                              onTap: onToggleSelection,
                            ),
                            const SizedBox(width: 6),
                            LevelBadge(level: pokemon.level),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: IconButton(
                          tooltip: pokemon.isFavorite
                              ? 'Remover dos favoritos'
                              : 'Favoritar',
                          visualDensity: VisualDensity.compact,
                          onPressed: onToggleFavorite,
                          icon: Icon(
                            pokemon.isFavorite
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: pokemon.isFavorite
                                ? AppColors.amber
                                : AppColors.subtle,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        PokemonFormat.displayName(pokemon.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      Text(
                        '"${pokemon.nickname}"',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TypeChips(types: pokemon.types, dense: true),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _CardAction(
                      icon: Icons.visibility_outlined,
                      tooltip: 'Ver detalhes',
                      onTap: onOpen,
                    ),
                    _CardAction(
                      icon: Icons.delete_outline_rounded,
                      tooltip: 'Soltar Pokémon',
                      onTap: onRelease,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionDot extends StatelessWidget {
  const _SelectionDot({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: selected,
      label: 'Selecionar para comparação',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: selected ? AppColors.brand : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.brand : AppColors.border,
              width: 1.5,
            ),
          ),
          child: selected
              ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
              : null,
        ),
      ),
    );
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      iconSize: 18,
      color: AppColors.muted,
      icon: Icon(icon),
    );
  }
}

class _TypeFilterChip extends StatelessWidget {
  const _TypeFilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.iconColor,
  });

  final String label;
  final IconData icon;
  final Color? iconColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? AppColors.brand : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.brand : AppColors.border,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: selected
                      ? Colors.white
                      : (iconColor ?? AppColors.muted),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.count,
    required this.onCompare,
    required this.onClear,
  });

  final int count;
  final VoidCallback? onCompare;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x331E2636),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Limpar seleção',
            onPressed: onClear,
            icon: const Icon(
              Icons.close_rounded,
              color: Colors.white70,
              size: 20,
            ),
          ),
          Expanded(
            child: Text(
              count == 1
                  ? '1 Pokémon selecionado'
                  : '$count Pokémon selecionados',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: const StadiumBorder(),
              disabledBackgroundColor: Colors.white24,
            ),
            onPressed: onCompare,
            child: Text(onCompare == null ? 'Selecione +1' : 'Comparar'),
          ),
        ],
      ),
    );
  }
}

class _FilterSheet extends StatelessWidget {
  const _FilterSheet({required this.controller});

  final PokedexController controller;

  static const _labels = {
    PokedexSort.recent: ('Mais recentes', Icons.schedule_rounded),
    PokedexSort.favorites: ('Favoritos primeiro', Icons.star_rounded),
    PokedexSort.level: ('Maior nível', Icons.trending_up_rounded),
    PokedexSort.name: ('Nome (A–Z)', Icons.sort_by_alpha_rounded),
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ordenar coleção',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final entry in _labels.entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(entry.value.$2, color: AppColors.muted),
                  title: Text(
                    entry.value.$1,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: controller.sort == entry.key
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.brand,
                        )
                      : null,
                  onTap: () => controller.updateFilters(sort: entry.key),
                ),
              const Divider(height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.brand,
                title: const Text(
                  'Somente favoritos',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                value: controller.onlyFavorites,
                onChanged: (value) =>
                    controller.updateFilters(onlyFavorites: value),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
