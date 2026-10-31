const BASE_URL = process.env.POKEAPI_BASE_URL || 'https://pokeapi.co/api/v2';

class PokeApiError extends Error {
  constructor(message, status) {
    super(message);
    this.name = 'PokeApiError';
    this.status = status;
  }
}

/**
 * Fetches a Pokemon from the public PokeAPI and reduces the huge payload
 * down to the fields the Flutter app actually renders.
 */
async function fetchPokemon(nameOrId) {
  const query = String(nameOrId).trim().toLowerCase();
  if (!query) throw new PokeApiError('Informe um nome ou ID de Pokemon.', 400);

  let response;
  try {
    response = await fetch(`${BASE_URL}/pokemon/${encodeURIComponent(query)}`);
  } catch (err) {
    throw new PokeApiError('Nao foi possivel conectar a PokeAPI.', 503);
  }

  if (response.status === 404) {
    throw new PokeApiError(`Pokemon "${nameOrId}" nao encontrado na PokeAPI.`, 404);
  }
  if (!response.ok) {
    throw new PokeApiError(`PokeAPI respondeu com status ${response.status}.`, 502);
  }

  return normalize(await response.json());
}

function normalize(raw) {
  const stats = {};
  for (const entry of raw.stats || []) {
    stats[entry.stat.name] = entry.base_stat;
  }

  return {
    pokemonId: raw.id,
    name: raw.name,
    height: raw.height,
    weight: raw.weight,
    baseExperience: raw.base_experience,
    types: (raw.types || []).map((t) => t.type.name),
    abilities: (raw.abilities || []).map((a) => a.ability.name),
    spriteUrl:
      raw.sprites?.front_default ||
      raw.sprites?.other?.['official-artwork']?.front_default ||
      null,
    artworkUrl:
      raw.sprites?.other?.['official-artwork']?.front_default ||
      raw.sprites?.front_default ||
      null,
    stats: {
      hp: stats.hp ?? 0,
      attack: stats.attack ?? 0,
      defense: stats.defense ?? 0,
      specialAttack: stats['special-attack'] ?? 0,
      specialDefense: stats['special-defense'] ?? 0,
      speed: stats.speed ?? 0,
    },
  };
}

module.exports = { fetchPokemon, PokeApiError };
