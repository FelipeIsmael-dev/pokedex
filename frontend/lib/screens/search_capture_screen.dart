import 'package:flutter/material.dart';

import '../models/capture_request.dart';
import '../models/pokemon_preview.dart';
import '../services/api_service.dart';
import '../theme/pokemon_types.dart';
import '../widgets/pokemon_sprite.dart';
import '../widgets/stat_bar.dart';
import '../widgets/type_chip.dart';

/// Screen 2 - searches the PokeAPI through our backend and saves the
/// Pokemon to the collection with nickname, level and battle notes.
class SearchCaptureScreen extends StatefulWidget {
  const SearchCaptureScreen({
    super.key,
    required this.api,
    required this.onCaptured,
  });

  final ApiService api;
  final VoidCallback onCaptured;

  @override
  State<SearchCaptureScreen> createState() => _SearchCaptureScreenState();
}

class _SearchCaptureScreenState extends State<SearchCaptureScreen> {
  final _formKey = GlobalKey<FormState>();
  final _searchController = TextEditingController();
  final _nicknameController = TextEditingController();
  final _notesController = TextEditingController();

  int _level = 5;
  PokemonPreview? _preview;
  bool _searching = false;
  bool _saving = false;
  String? _searchError;

  @override
  void dispose() {
    _searchController.dispose();
    _nicknameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final term = _searchController.text.trim();
    if (term.isEmpty) {
      setState(() => _searchError = 'Digite um nome ou ID para buscar.');
      return;
    }

    setState(() {
      _searching = true;
      _searchError = null;
      _preview = null;
    });

    try {
      final result = await widget.api.searchPokemon(term);
      if (!mounted) return;
      setState(() {
        _preview = result;
        _searching = false;
        // Pre-fill the nickname with the official name as a starting point.
        if (_nicknameController.text.trim().isEmpty) {
          _nicknameController.text = result.name;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _searchError = e.message;
        _searching = false;
      });
    }
  }

  Future<void> _capture() async {
    if (_preview == null) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final saved = await widget.api.capturePokemon(
        CaptureRequest(
          nameOrId: _preview!.pokemonId.toString(),
          nickname: _nicknameController.text.trim(),
          level: _level,
          notes: _notesController.text.trim(),
        ),
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _preview = null;
        _level = 5;
      });
      _searchController.clear();
      _nicknameController.clear();
      _notesController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${saved.nickname} capturado com sucesso!')),
      );
      widget.onCaptured();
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
    return Scaffold(
      appBar: AppBar(title: const Text('Buscar e Capturar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              labelText: 'Nome ou ID oficial do Pokemon',
              hintText: 'ex.: pikachu ou 25',
              prefixIcon: const Icon(Icons.travel_explore),
              errorText: _searchError,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _searching ? null : _search,
            icon: _searching
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.search),
            label: Text(_searching ? 'Buscando...' : 'Buscar na PokeAPI'),
          ),
          const SizedBox(height: 20),
          if (_preview != null) ...[
            _buildPreview(_preview!),
            const SizedBox(height: 20),
            _buildForm(),
          ] else if (!_searching)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Column(
                children: [
                  Icon(Icons.catching_pokemon, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    'Busque um Pokemon para ver a pre-visualizacao\n'
                    'e preencher os dados da captura.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPreview(PokemonPreview pokemon) {
    final accent = PokemonTypes.colorOf(
      pokemon.types.isEmpty ? 'normal' : pokemon.types.first,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: accent.withValues(alpha: 0.18),
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                PokemonSprite(url: pokemon.artworkUrl, size: 140),
                Text(
                  '${pokemon.name.toUpperCase()}  #${pokemon.pokemonId}',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final type in pokemon.types) TypeChip(type: type),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _Info(
                      label: 'Altura',
                      value: '${((pokemon.height ?? 0) / 10).toStringAsFixed(1)} m',
                    ),
                    _Info(
                      label: 'Peso',
                      value: '${((pokemon.weight ?? 0) / 10).toStringAsFixed(1)} kg',
                    ),
                    _Info(
                      label: 'Base XP',
                      value: '${pokemon.baseExperience ?? 0}',
                    ),
                  ],
                ),
                const Divider(height: 24),
                Text(
                  'Status base',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                for (final entry in pokemon.stats.entries)
                  StatBar(
                    label: entry.$1,
                    value: entry.$2,
                    max: 200,
                    color: accent,
                  ),
                if (pokemon.abilities.isNotEmpty) ...[
                  const Divider(height: 24),
                  Text(
                    'Habilidades: ${pokemon.abilities.join(', ')}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dados da captura',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nicknameController,
                decoration: const InputDecoration(
                  labelText: 'Apelido (nickname)',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Informe um apelido.'
                    : null,
              ),
              const SizedBox(height: 16),
              Text('Nivel: $_level',
                  style: Theme.of(context).textTheme.bodyMedium),
              Slider(
                value: _level.toDouble(),
                min: 1,
                max: 100,
                divisions: 99,
                label: '$_level',
                onChanged: (value) => setState(() => _level = value.round()),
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
                  onPressed: _saving ? null : _capture,
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.catching_pokemon),
                  label: Text(
                    _saving ? 'Salvando...' : 'Capturar / Salvar na Colecao',
                  ),
                ),
              ),
            ],
          ),
        ),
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
