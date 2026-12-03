import 'package:flutter/material.dart';

import '../models/capture_request.dart';
import '../models/my_pokemon.dart';
import '../models/pokemon_preview.dart';
import '../services/api_service.dart';
import '../state/pokedex_controller.dart';
import '../theme/app_theme.dart';
import '../theme/pokemon_types.dart';
import '../utils/pokemon_format.dart';
import '../widgets/app_header.dart';
import '../widgets/badges.dart';
import '../widgets/feedback.dart';
import '../widgets/pokemon_sprite.dart';
import '../widgets/stat_bar.dart';
import '../widgets/surface_card.dart';
import '../widgets/trainer_form.dart';
import '../widgets/type_chip.dart';

class SearchCaptureScreen extends StatefulWidget {
  const SearchCaptureScreen({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onCaptured,
  });

  final PokedexController controller;
  final VoidCallback onBack;
  final ValueChanged<MyPokemon> onCaptured;

  @override
  State<SearchCaptureScreen> createState() => _SearchCaptureScreenState();
}

class _SearchCaptureScreenState extends State<SearchCaptureScreen> {
  static const _suggestions = ['pikachu', 'charizard', 'garchomp', 'gengar', '445'];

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

  Future<void> _search([String? value]) async {
    if (value != null) _searchController.text = value;
    final term = _searchController.text.trim();
    if (term.isEmpty) {
      setState(() => _searchError = 'Digite um nome ou número para buscar.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _searching = true;
      _searchError = null;
    });

    try {
      final result = await widget.controller.api.searchPokemon(term);
      if (!mounted) return;
      setState(() {
        _preview = result;
        _searching = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _preview = null;
        _searchError = e.message;
        _searching = false;
      });
    }
  }

  void _reset() {
    _searchController.clear();
    _nicknameController.clear();
    _notesController.clear();
    setState(() {
      _preview = null;
      _searchError = null;
      _level = 5;
    });
  }

  Future<void> _capture() async {
    final preview = _preview;
    if (preview == null || !_formKey.currentState!.validate()) return;

    final typed = _nicknameController.text.trim();
    setState(() => _saving = true);
    try {
      final saved = await widget.controller.capture(
        CaptureRequest(
          nameOrId: preview.pokemonId.toString(),
          nickname: typed.isEmpty ? PokemonFormat.displayName(preview.name) : typed,
          level: _level,
          notes: _notesController.text.trim(),
        ),
      );
      if (!mounted) return;
      setState(() => _saving = false);
      _reset();
      showAppSnack(context, '${saved.nickname} foi adicionado à sua Pokédex!');
      widget.onCaptured(saved);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
          child: PageHeader(
            overline: 'Novo Registro',
            title: 'Importar Pokémon',
            onBack: widget.onBack,
            trailing: RoundIconButton(
              icon: Icons.close_rounded,
              tooltip: 'Limpar busca',
              onPressed: _reset,
              size: 36,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _buildSearchCard(),
              const SizedBox(height: 16),
              if (preview != null) ...[
                _PreviewCard(pokemon: preview),
                const SizedBox(height: 24),
                _buildForm(preview),
              ] else if (_searching)
                const Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                _buildIdle(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchCard() {
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text('Consulta Oficial', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              ),
              Icon(Icons.bolt_rounded, size: 14, color: AppColors.blue),
              SizedBox(width: 2),
              Text(
                'PokéAPI v2',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.blue),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: const InputDecoration(
                    hintText: 'Nome ou número',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  minimumSize: const Size(0, 48),
                ),
                onPressed: _searching ? null : _search,
                icon: _searching ? const ButtonProgress() : const Icon(Icons.catching_pokemon, size: 18),
                label: const Text('Buscar'),
              ),
            ],
          ),
          if (_searchError != null || _preview != null) ...[
            const SizedBox(height: 10),
            StatusBanner(
              success: _searchError == null,
              message: _searchError ?? 'Sincronizado: dados oficiais obtidos com sucesso',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIdle() {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        children: [
          const EmptyState(
            icon: Icons.travel_explore_rounded,
            title: 'Encontre um Pokémon',
            message: 'Busque pelo nome ou número oficial para ver os dados e registrá-lo na sua coleção.',
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final suggestion in _suggestions)
                ActionChip(
                  label: Text(suggestion),
                  avatar: const Icon(Icons.north_east_rounded, size: 14),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  shape: const StadiumBorder(),
                  onPressed: () => _search(suggestion),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildForm(PokemonPreview preview) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Personalização do Treinador'),
          const SizedBox(height: 16),
          NicknameField(
            controller: _nicknameController,
            hint: PokemonFormat.displayName(preview.name),
            optional: true,
          ),
          const SizedBox(height: 16),
          LevelPicker(level: _level, onChanged: (value) => setState(() => _level = value)),
          const SizedBox(height: 16),
          NotesField(controller: _notesController),
          const SizedBox(height: 28),
          PrimaryActionButton(
            label: 'Capturar / Adicionar à Pokédex',
            icon: Icons.catching_pokemon,
            busy: _saving,
            onPressed: _capture,
          ),
        ],
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.pokemon});

  final PokemonPreview pokemon;

  @override
  Widget build(BuildContext context) {
    final accent = PokemonTypes.primaryColorOf(pokemon.types);

    return SurfaceCard(
      child: Column(
        children: [
          Row(
            children: [
              Pill(
                label: PokemonFormat.dexNumber(pokemon.pokemonId),
                background: AppColors.navy,
                foreground: Colors.white,
                fontSize: 11,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  PokemonFormat.generation(pokemon.pokemonId),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.muted),
                ),
              ),
              const Pill(
                label: 'Validado via PokéAPI',
                icon: Icons.verified_rounded,
                background: AppColors.greenSoft,
                foreground: AppColors.green,
              ),
            ],
          ),
          const SizedBox(height: 14),
          SpriteStage(url: pokemon.artworkUrl ?? pokemon.spriteUrl, color: accent, height: 170, spriteSize: 150),
          const SizedBox(height: 14),
          Text(
            PokemonFormat.displayName(pokemon.name),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.6),
          ),
          if (pokemon.abilities.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                pokemon.abilities.map(PokemonFormat.displayName).join(' · '),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w500),
              ),
            ),
          const SizedBox(height: 10),
          TypeChips(types: pokemon.types, alignment: WrapAlignment.center),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: InfoTile(
                  icon: Icons.straighten_rounded,
                  label: 'Altura',
                  value: PokemonFormat.height(pokemon.height),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InfoTile(
                  icon: Icons.scale_rounded,
                  label: 'Peso',
                  value: PokemonFormat.weight(pokemon.weight),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          BaseStatsPanel(stats: pokemon.stats),
        ],
      ),
    );
  }
}
