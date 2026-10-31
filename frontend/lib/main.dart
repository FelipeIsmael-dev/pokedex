import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'services/api_service.dart';

void main() {
  runApp(PokedexApp(api: ApiService()));
}

class PokedexApp extends StatelessWidget {
  const PokedexApp({super.key, required this.api});

  final ApiService api;

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFE3350D),
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: 'Minha Pokedex',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        appBarTheme: AppBarTheme(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          isDense: true,
        ),
      ),
      home: HomeShell(api: api),
    );
  }
}
