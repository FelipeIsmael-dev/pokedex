const { STAT_KEYS } = require('../../shared/validation');

function rank(pokemons, readValue) {
  const values = pokemons.map((pokemon) => ({
    id: pokemon.id,
    nickname: pokemon.nickname,
    value: readValue(pokemon),
  }));
  const max = Math.max(...values.map((entry) => entry.value));

  return {
    max,
    values: values.map((entry) => ({ ...entry, isHighest: max > 0 && entry.value === max })),
  };
}

function buildComparison(pokemons) {
  return {
    pokemons,
    comparison: STAT_KEYS.map((stat) => ({
      stat,
      ...rank(pokemons, (pokemon) => pokemon.stats[stat]),
    })),
    levelComparison: rank(pokemons, (pokemon) => pokemon.level),
  };
}

module.exports = { buildComparison };
