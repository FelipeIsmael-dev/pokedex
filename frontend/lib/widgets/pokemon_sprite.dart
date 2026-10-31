import 'package:flutter/material.dart';

/// Network sprite with its own loading and error states.
class PokemonSprite extends StatelessWidget {
  const PokemonSprite({super.key, required this.url, this.size = 72});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return Icon(Icons.catching_pokemon, size: size, color: Colors.grey);
    }
    return Image.network(
      url!,
      width: size,
      height: size,
      fit: BoxFit.contain,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return SizedBox(
          width: size,
          height: size,
          child: const Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stack) =>
          Icon(Icons.broken_image_outlined, size: size, color: Colors.grey),
    );
  }
}
