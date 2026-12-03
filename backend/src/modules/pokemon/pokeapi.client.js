const {
  NotFoundError,
  BadGatewayError,
  ServiceUnavailableError,
  GatewayTimeoutError,
} = require('../../shared/errors');
const { pokemonSchema, pokeApiPokemonSchema } = require('./pokemon.schemas');

const MAX_RESPONSE_BYTES = 5 * 1024 * 1024;

const STAT_NAMES = {
  hp: 'hp',
  attack: 'attack',
  defense: 'defense',
  'special-attack': 'specialAttack',
  'special-defense': 'specialDefense',
  speed: 'speed',
};

function normalize(raw) {
  const stats = { hp: 0, attack: 0, defense: 0, specialAttack: 0, specialDefense: 0, speed: 0 };
  for (const entry of raw.stats) {
    const key = STAT_NAMES[entry.stat.name];
    if (key) stats[key] = entry.base_stat;
  }

  const officialArtwork = raw.sprites?.other?.['official-artwork']?.front_default ?? null;
  const frontDefault = raw.sprites?.front_default ?? null;

  return {
    pokemonId: raw.id,
    name: raw.name,
    height: raw.height ?? null,
    weight: raw.weight ?? null,
    baseExperience: raw.base_experience ?? null,
    types: [...raw.types].sort((a, b) => a.slot - b.slot).map((entry) => entry.type.name),
    abilities: raw.abilities.filter((entry) => entry.ability).map((entry) => entry.ability.name),
    spriteUrl: frontDefault ?? officialArtwork,
    artworkUrl: officialArtwork ?? frontDefault,
    stats,
  };
}

function toPokemon(payload) {
  const raw = pokeApiPokemonSchema.safeParse(payload);
  if (!raw.success) throw new BadGatewayError('A PokéAPI retornou dados em formato inesperado.');

  const pokemon = pokemonSchema.safeParse(normalize(raw.data));
  if (!pokemon.success) throw new BadGatewayError('A PokéAPI retornou dados fora dos limites esperados.');

  return pokemon.data;
}

function isTimeout(error) {
  return error?.name === 'TimeoutError' || error?.cause?.name === 'TimeoutError';
}

function createPokeApiClient({ baseUrl, timeoutMs, fetchImpl = globalThis.fetch }) {
  const base = new URL(baseUrl.endsWith('/') ? baseUrl : `${baseUrl}/`);

  async function request(url) {
    try {
      const response = await fetchImpl(url, {
        method: 'GET',
        headers: { accept: 'application/json' },
        redirect: 'error',
        signal: AbortSignal.timeout(timeoutMs),
      });
      return response;
    } catch (error) {
      if (isTimeout(error)) {
        throw new GatewayTimeoutError('A PokéAPI demorou demais para responder.', { cause: error });
      }
      throw new ServiceUnavailableError('Não foi possível conectar à PokéAPI.', { cause: error });
    }
  }

  async function readJson(response) {
    const declaredLength = Number(response.headers.get('content-length'));
    if (declaredLength > MAX_RESPONSE_BYTES) {
      throw new BadGatewayError('A resposta da PokéAPI excede o tamanho permitido.');
    }

    let text;
    try {
      text = await response.text();
    } catch (error) {
      if (isTimeout(error)) {
        throw new GatewayTimeoutError('A PokéAPI demorou demais para responder.', { cause: error });
      }
      throw new BadGatewayError('Falha ao ler a resposta da PokéAPI.', { cause: error });
    }

    if (Buffer.byteLength(text) > MAX_RESPONSE_BYTES) {
      throw new BadGatewayError('A resposta da PokéAPI excede o tamanho permitido.');
    }

    try {
      return JSON.parse(text);
    } catch (error) {
      throw new BadGatewayError('A PokéAPI retornou um JSON inválido.', { cause: error });
    }
  }

  async function getPokemon(nameOrId) {
    const url = new URL(`pokemon/${encodeURIComponent(nameOrId)}`, base);
    const response = await request(url);

    if (response.status === 404) {
      throw new NotFoundError(`Pokémon "${nameOrId}" não encontrado na PokéAPI.`);
    }
    if (!response.ok) {
      throw new BadGatewayError(`A PokéAPI respondeu com status ${response.status}.`);
    }

    return toPokemon(await readJson(response));
  }

  return { getPokemon };
}

module.exports = { createPokeApiClient };
