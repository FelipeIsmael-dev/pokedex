import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'my_pokedex_screen.dart';
import 'search_capture_screen.dart';

/// Holds the two main tabs: the saved collection and the capture screen.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.api});

  final ApiService api;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _pokedexKey = GlobalKey<MyPokedexScreenState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          MyPokedexScreen(key: _pokedexKey, api: widget.api),
          SearchCaptureScreen(
            api: widget.api,
            // After a capture, refresh the collection and jump to it.
            onCaptured: () {
              _pokedexKey.currentState?.reload();
              setState(() => _index = 0);
            },
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.catching_pokemon_outlined),
            selectedIcon: Icon(Icons.catching_pokemon),
            label: 'Minha Pokedex',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search),
            label: 'Buscar e Capturar',
          ),
        ],
      ),
    );
  }
}
