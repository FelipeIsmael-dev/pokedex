class PokemonFormat {
  static const _generations = [
    (151, 'I', 'Kanto'),
    (251, 'II', 'Johto'),
    (386, 'III', 'Hoenn'),
    (493, 'IV', 'Sinnoh'),
    (649, 'V', 'Unova'),
    (721, 'VI', 'Kalos'),
    (809, 'VII', 'Alola'),
    (905, 'VIII', 'Galar'),
    (1025, 'IX', 'Paldea'),
  ];

  static String dexNumber(int pokemonId) => '#${pokemonId.toString().padLeft(4, '0')}';

  static String generation(int pokemonId) {
    for (final (lastId, roman, region) in _generations) {
      if (pokemonId <= lastId) return 'GEN $roman • ${region.toUpperCase()}';
    }
    return 'FORMA ALTERNATIVA';
  }

  static String displayName(String name) => name
      .split('-')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join('-');

  static String height(int? decimeters) => '${_decimal(decimeters)} m';

  static String weight(int? hectograms) => '${_decimal(hectograms)} kg';

  static String multiplier(double value) {
    final doubled = value * 2;
    final fixed = value.toStringAsFixed(doubled == doubled.roundToDouble() ? 1 : 2);
    return 'x${fixed.replaceAll('.', ',')}';
  }

  static String _decimal(int? tenths) =>
      tenths == null ? '—' : (tenths / 10).toStringAsFixed(1).replaceAll('.', ',');
}
