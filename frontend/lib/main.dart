import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'services/api_service.dart';
import 'state/pokedex_controller.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(PokedexApp(controller: PokedexController(ApiService())));
}

class PokedexApp extends StatelessWidget {
  const PokedexApp({super.key, required this.controller});

  final PokedexController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pokédex',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: HomeShell(controller: controller),
    );
  }
}
