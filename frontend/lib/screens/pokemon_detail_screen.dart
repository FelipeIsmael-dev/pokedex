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
import '../widgets/stat_bar.dart';
import '../widgets/surface_card.dart';
import '../widgets/trainer_form.dart';
import '../widgets/type_chip.dart';

class PokemonDetailScreen extends StatefulWidget {
  const PokemonDetailScreen({
    super.key,
    required this.controller,
    required this.pokemon,
    required this.onBack,
  });

  final PokedexController controller;
  final MyPokemon? pokemon;
  final VoidCallback onBack;

  @override
  State<PokemonDetailScreen> createState() => _PokemonDetailScreenState();
}

class _PokemonDetailScreenState extends State<PokemonDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nicknameController;
  late final TextEditingController _notesController;
  late int _level;
  bool _showArtwork = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nicknameController = TextEditingController(text: widget.pokemon?.nickname ?? '');
    _notesController = TextEditingController(text: widget.pokemon?.notes ?? '');
    _level = widget.pokemon?.level ?? 1;
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save(MyPokemon pokemon) async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _saving = true);
    try {
      await widget.controller.save(
        pokemon.copyWith(
          nickname: _nicknameController.text.trim(),
          level: _level,
          notes: _notesController.text.trim(),
        ),
      );
      if (mounted) showAppSnack(context, 'Alterações salvas.');
    } on ApiException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleFavorite(MyPokemon pokemon) async {
    try {
      await widget.controller.toggleFavorite(pokemon);
    } on ApiException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    }
  }

  Future<void> _release(MyPokemon pokemon) async {
    if (!await confirmRelease(context, pokemon)) return;
    try {
      await widget.controller.release(pokemon);
      if (!mounted) return;
      showAppSnack(context, '${pokemon.nickname} foi solto.');
      widget.onBack();
    } on ApiException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pokemon = widget.pokemon;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
          child: PageHeader(
            title: 'Detalhes do Pokémon',
            onBack: widget.onBack,
            trailing: pokemon == null
                ? null
                : FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brandSoft,
                      foregroundColor: AppColors.brand,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => _release(pokemon),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Soltar'),
                  ),
          ),
        ),
        Expanded(
          child: pokemon == null
              ? EmptyState(
                  icon: Icons.article_outlined,
                  title: 'Nenhum Pokémon aberto',
                  message: 'Toque em um card da sua Pokédex para ver os detalhes e editar os dados.',
                  actionLabel: 'Ir para a Pokédex',
                  onAction: widget.onBack,
                )
              : _buildContent(pokemon),
        ),
      ],
    );
  }

  Widget _buildContent(MyPokemon pokemon) {
    final accent = PokemonTypes.primaryColorOf(pokemon.types);
    final image = _showArtwork ? (pokemon.artworkUrl ?? pokemon.spriteUrl) : (pokemon.spriteUrl ?? pokemon.artworkUrl);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Pill(
                    label: PokemonFormat.dexNumber(pokemon.pokemonId),
                    background: AppColors.navy,
                    foreground: Colors.white,
                    fontSize: 11,
                  ),
                  const SizedBox(width: 6),
                  LevelBadge(level: pokemon.level, light: true, large: true),
                  const Spacer(),
                  IconButton(
                    tooltip: pokemon.isFavorite ? 'Remover dos favoritos' : 'Favoritar',
                    onPressed: () => _toggleFavorite(pokemon),
                    icon: Icon(
                      pokemon.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: pokemon.isFavorite ? AppColors.amber : AppColors.subtle,
                    ),
                  ),
                ],
              ),
              Text(
                PokemonFormat.displayName(pokemon.name),
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -0.7),
              ),
              Text(
                '"${pokemon.nickname}"  ·  ${PokemonFormat.generation(pokemon.pokemonId)}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              TypeChips(types: pokemon.types),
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
            ],
          ),
        ),
        const SizedBox(height: 16),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Galeria de Sprites'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _GalleryTab(
                    label: 'Artwork Oficial',
                    selected: _showArtwork,
                    onTap: () => setState(() => _showArtwork = true),
                  ),
                  _GalleryTab(
                    label: 'Sprite Clássico',
                    selected: !_showArtwork,
                    onTap: () => setState(() => _showArtwork = false),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SpriteStage(url: image, color: accent, height: 190, spriteSize: 170),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SurfaceCard(child: BaseStatsPanel(stats: pokemon.stats, title: 'Atributos Base')),
        const SizedBox(height: 24),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Personalização'),
              const SizedBox(height: 16),
              NicknameField(controller: _nicknameController),
              const SizedBox(height: 16),
              LevelPicker(level: _level, onChanged: (value) => setState(() => _level = value)),
              const SizedBox(height: 16),
              NotesField(controller: _notesController),
              const SizedBox(height: 28),
              PrimaryActionButton(
                label: 'Salvar Alterações',
                icon: Icons.save_rounded,
                busy: _saving,
                onPressed: () => _save(pokemon),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GalleryTab extends StatelessWidget {
  const _GalleryTab({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.brand : AppColors.surfaceTint,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}
