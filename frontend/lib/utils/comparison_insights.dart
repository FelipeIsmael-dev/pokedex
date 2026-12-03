import '../models/my_pokemon.dart';
import '../theme/pokemon_types.dart';
import '../theme/stat_styles.dart';

class TypeMatchup {
  const TypeMatchup({required this.multiplier, required this.attackType});

  final double multiplier;
  final String? attackType;

  static TypeMatchup best(List<String> attackerTypes, List<String> defenderTypes) {
    var best = const TypeMatchup(multiplier: 1, attackType: null);
    var first = true;
    for (final type in attackerTypes) {
      final value = TypeChart.multiplier(type, defenderTypes);
      if (first || value > best.multiplier) {
        best = TypeMatchup(multiplier: value, attackType: type);
        first = false;
      }
    }
    return best;
  }
}

class ElementalAdvantage {
  const ElementalAdvantage({
    required this.favoredIndex,
    required this.firstAttack,
    required this.secondAttack,
  });

  final int? favoredIndex;
  final TypeMatchup firstAttack;
  final TypeMatchup secondAttack;

  TypeMatchup? get favoredAttack =>
      favoredIndex == null ? null : (favoredIndex == 0 ? firstAttack : secondAttack);

  TypeMatchup? get opposingAttack =>
      favoredIndex == null ? null : (favoredIndex == 0 ? secondAttack : firstAttack);

  static ElementalAdvantage between(MyPokemon first, MyPokemon second) {
    final firstAttack = TypeMatchup.best(first.types, second.types);
    final secondAttack = TypeMatchup.best(second.types, first.types);

    int? favored;
    if (firstAttack.multiplier > secondAttack.multiplier) favored = 0;
    if (secondAttack.multiplier > firstAttack.multiplier) favored = 1;

    return ElementalAdvantage(
      favoredIndex: favored,
      firstAttack: firstAttack,
      secondAttack: secondAttack,
    );
  }
}

class StatHighlight {
  const StatHighlight({
    required this.stat,
    required this.leaderIndex,
    required this.difference,
  });

  final StatStyle stat;
  final int leaderIndex;
  final int difference;

  static List<StatHighlight> between(MyPokemon first, MyPokemon second, {int limit = 3}) {
    final highlights = <StatHighlight>[];
    for (final stat in StatStyles.all) {
      final diff = stat.valueOf(first.stats) - stat.valueOf(second.stats);
      if (diff == 0) continue;
      highlights.add(StatHighlight(stat: stat, leaderIndex: diff > 0 ? 0 : 1, difference: diff.abs()));
    }
    highlights.sort((a, b) => b.difference.compareTo(a.difference));
    return highlights.take(limit).toList(growable: false);
  }
}
