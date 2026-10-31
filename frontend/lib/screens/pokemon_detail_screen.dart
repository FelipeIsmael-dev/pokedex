import 'package:flutter/material.dart';

import '../models/my_pokemon.dart';
import '../services/api_service.dart';
import '../theme/pokemon_types.dart';
import '../widgets/pokemon_sprite.dart';
import '../widgets/stat_bar.dart';
import '../widgets/type_chip.dart';

/// Screen 3 - full details of a saved Pokemon with editable nickname,
/// level and notes (PUT /api/my-pokemons/:id).
class PokemonDetailScreen extends StatefulWidget {
  const PokemonDetailScreen({
    super.key,
    required this.api,
    required this.pokemon,
  });

  final ApiService api;
  final MyPokemon pokemon;

  @override
  State<PokemonDetailScreen> createState() => _PokemonDetailScreenState();
}

class _PokemonDetailScreenState extends State<PokemonDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nicknameController;
  late final TextEditingController _notesController;
  late int _level;
  late MyPokemon _pokemon;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _pokemon = widget.pokemon;
    _nicknameController = TextEditingController(text: _pokemon.nickname);
    _notesController = TextEditingController(text: _pokemon.notes);
    _level = _pokemon.level;
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final updated = await widget.api.updatePokemon(
        _pokemon.id,
        nickname: _nicknameController.text.trim(),
        level: _level,
        notes: _notesController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _pokemon = updated;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alteracoes salvas.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = PokemonTypes.colorOf(
      _pokemon.types.isEmpty ? 'normal' : _pokemon.types.first,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_pokemon.nickname),
        // Hand the updated record back to the list screen.
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(_pokemon),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: Container(
              width: double.infinity,
              color: accent.withValues(alpha: 0.18),
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  PokemonSprite(url: _pokemon.artworkUrl, size: 160),
                  Text(
                    _pokemon.nickname,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text('${_pokemon.name}  #${_pokemon.pokemonId}'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final type in _pokemon.types) TypeChip(type: type),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _Info(label: 'Nivel', value: '${_pokemon.level}'),
                      _Info(
                        label: 'Altura',
                        value:
                            '${((_pokemon.height ?? 0) / 10).toStringAsFixed(1)} m',
                      ),
                      _Info(
                        label: 'Peso',
                        value:
                            '${((_pokemon.weight ?? 0) / 10).toStringAsFixed(1)} kg',
                      ),
                      _Info(label: 'Total', value: '${_pokemon.stats.total}'),
                    ],
                  ),
                  const Divider(height: 28),
                  Text('Status base',
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 4),
                  for (final entry in _pokemon.stats.entries)
                    StatBar(
                      label: entry.$1,
                      value: entry.$2,
                      max: 200,
                      color: accent,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Form(
            key: _formKey,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Editar dados customizados',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nicknameController,
                      decoration: const InputDecoration(
                        labelText: 'Apelido (nickname)',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                              ? 'Informe um apelido.'
                              : null,
                    ),
                    const SizedBox(height: 16),
                    Text('Nivel: $_level'),
                    Slider(
                      value: _level.toDouble(),
                      min: 1,
                      max: 100,
                      divisions: 99,
                      label: '$_level',
                      onChanged: (value) =>
                          setState(() => _level = value.round()),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Anotacoes estrategicas / notas de batalha',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save),
                        label: Text(
                            _saving ? 'Salvando...' : 'Salvar alteracoes'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
