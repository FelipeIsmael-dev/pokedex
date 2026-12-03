import 'package:flutter/material.dart';

import '../models/my_pokemon.dart';
import '../theme/app_theme.dart';

Future<bool> confirmRelease(BuildContext context, MyPokemon pokemon) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: AppColors.navy.withValues(alpha: 0.55),
    builder: (context) => _ReleaseDialog(pokemon: pokemon),
  );
  return result ?? false;
}

class _ReleaseDialog extends StatelessWidget {
  const _ReleaseDialog({required this.pokemon});

  final MyPokemon pokemon;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(color: AppColors.brandSoft, shape: BoxShape.circle),
              child: const Icon(Icons.warning_amber_rounded, color: AppColors.brand, size: 28),
            ),
            const SizedBox(height: 16),
            const Text(
              'Soltar Pokémon?',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                style: const TextStyle(color: AppColors.muted, height: 1.45, fontSize: 14),
                children: [
                  const TextSpan(text: 'Tem certeza que deseja soltar '),
                  TextSpan(
                    text: pokemon.nickname,
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink),
                  ),
                  const TextSpan(
                    text: '? Esta ação removerá o Pokémon da sua coleção permanentemente.',
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(true),
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                label: const Text('Sim, Soltar Pokémon'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.blueSoft,
                  foregroundColor: AppColors.blue,
                ),
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
