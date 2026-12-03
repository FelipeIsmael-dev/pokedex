import 'package:flutter/material.dart';

import '../state/pokedex_controller.dart';
import '../widgets/app_bottom_nav.dart';
import 'comparison_screen.dart';
import 'my_pokedex_screen.dart';
import 'pokemon_detail_screen.dart';
import 'search_capture_screen.dart';

class HomeTabs {
  static const pokedex = 0;
  static const search = 1;
  static const details = 2;
  static const compare = 3;
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final PokedexController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _items = [
    AppNavItem('Pokédex', Icons.grid_view_outlined, Icons.grid_view_rounded),
    AppNavItem('Buscar', Icons.manage_search_outlined, Icons.manage_search_rounded),
    AppNavItem('Detalhes', Icons.article_outlined, Icons.article_rounded),
    AppNavItem('Comparar', Icons.compare_arrows_outlined, Icons.compare_arrows_rounded),
  ];

  int _index = HomeTabs.pokedex;

  PokedexController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  void _go(int index) => setState(() => _index = index);

  void _openDetails(int id) {
    _controller.focus(id);
    _go(HomeTabs.details);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == HomeTabs.pokedex,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(HomeTabs.pokedex);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _index,
            children: [
              MyPokedexScreen(
                controller: _controller,
                onOpenDetails: _openDetails,
                onAdd: () => _go(HomeTabs.search),
                onCompare: () => _go(HomeTabs.compare),
              ),
              SearchCaptureScreen(
                controller: _controller,
                onBack: () => _go(HomeTabs.pokedex),
                onCaptured: (pokemon) => _openDetails(pokemon.id),
              ),
              ListenableBuilder(
                listenable: _controller,
                builder: (context, _) {
                  final pokemon = _controller.focused;
                  return PokemonDetailScreen(
                    key: ValueKey(pokemon?.id),
                    controller: _controller,
                    pokemon: pokemon,
                    onBack: () => _go(HomeTabs.pokedex),
                  );
                },
              ),
              if (_index == HomeTabs.compare)
                ComparisonScreen(
                  controller: _controller,
                  onChangeSelection: () => _go(HomeTabs.pokedex),
                )
              else
                const SizedBox.shrink(),
            ],
          ),
        ),
        bottomNavigationBar: AppBottomNav(
          items: _items,
          currentIndex: _index,
          onSelected: _go,
        ),
      ),
    );
  }
}
