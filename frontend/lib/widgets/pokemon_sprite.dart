import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class PokemonSprite extends StatelessWidget {
  const PokemonSprite({super.key, required this.url, this.size = 72});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final placeholder = Icon(Icons.catching_pokemon, size: size * 0.6, color: AppColors.subtle);
    if (url == null || url!.isEmpty) {
      return SizedBox(width: size, height: size, child: Center(child: placeholder));
    }
    return Image.network(
      url!,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return SizedBox(
          width: size,
          height: size,
          child: const Center(
            child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        );
      },
      errorBuilder: (context, error, stack) =>
          SizedBox(width: size, height: size, child: Center(child: placeholder)),
    );
  }
}

class SpriteStage extends StatelessWidget {
  const SpriteStage({
    super.key,
    required this.url,
    required this.color,
    this.height = 140,
    this.spriteSize = 120,
    this.radius = 16,
  });

  final String? url;
  final Color color;
  final double? height;
  final double spriteSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: 0.16), color.withValues(alpha: 0.05)],
        ),
      ),
      alignment: Alignment.center,
      child: PokemonSprite(url: url, size: spriteSize),
    );
  }
}
