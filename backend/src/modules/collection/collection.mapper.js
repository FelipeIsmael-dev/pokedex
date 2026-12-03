function toIsoString(value) {
  return value instanceof Date ? value.toISOString() : new Date(value).toISOString();
}

function toCapturedPokemon(row) {
  return {
    id: row.id,
    pokemonId: row.pokemon_id,
    name: row.name,
    nickname: row.nickname,
    level: row.level,
    notes: row.notes,
    isFavorite: row.is_favorite,
    spriteUrl: row.sprite_url,
    artworkUrl: row.artwork_url,
    types: row.types,
    stats: {
      hp: row.hp,
      attack: row.attack,
      defense: row.defense,
      specialAttack: row.special_attack,
      specialDefense: row.special_defense,
      speed: row.speed,
    },
    height: row.height,
    weight: row.weight,
    createdAt: toIsoString(row.created_at),
    updatedAt: toIsoString(row.updated_at),
  };
}

module.exports = { toCapturedPokemon };
