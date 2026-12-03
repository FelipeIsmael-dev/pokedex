const { createApp } = require('../src/app');
const { createLogger } = require('../src/shared/logger');
const { createCollectionService } = require('../src/modules/collection');
const { NotFoundError } = require('../src/shared/errors');

const testConfig = Object.freeze({
  env: 'test',
  corsOrigins: ['http://localhost:8080'],
  trustProxy: false,
  rateLimit: { windowMs: 60_000, max: 1000 },
});

function pokemonFixture(overrides = {}) {
  return {
    pokemonId: 25,
    name: 'pikachu',
    height: 4,
    weight: 60,
    baseExperience: 112,
    types: ['electric'],
    abilities: ['static', 'lightning-rod'],
    spriteUrl: 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/25.png',
    artworkUrl: 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/25.png',
    stats: { hp: 35, attack: 55, defense: 40, specialAttack: 50, specialDefense: 50, speed: 90 },
    ...overrides,
  };
}

const SPECIES = {
  pikachu: pokemonFixture(),
  charizard: pokemonFixture({
    pokemonId: 6,
    name: 'charizard',
    types: ['fire', 'flying'],
    stats: { hp: 78, attack: 84, defense: 78, specialAttack: 109, specialDefense: 85, speed: 100 },
  }),
};

function createFakePokemonService() {
  return {
    async search(nameOrId) {
      const pokemon = Object.values(SPECIES).find(
        (species) => species.name === nameOrId || String(species.pokemonId) === nameOrId
      );
      if (!pokemon) throw new NotFoundError(`Pokémon "${nameOrId}" não encontrado na PokéAPI.`);
      return pokemon;
    },
  };
}

function createInMemoryRepository() {
  const rows = new Map();
  let sequence = 0;

  function toDto(row) {
    const { species } = row;
    return {
      id: row.id,
      pokemonId: species.pokemonId,
      name: species.name,
      nickname: row.nickname,
      level: row.level,
      notes: row.notes,
      isFavorite: row.isFavorite,
      spriteUrl: species.spriteUrl,
      artworkUrl: species.artworkUrl,
      types: species.types,
      stats: species.stats,
      height: species.height,
      weight: species.weight,
      createdAt: row.createdAt.toISOString(),
      updatedAt: row.updatedAt.toISOString(),
    };
  }

  return {
    rows,
    async list({ limit, offset }) {
      return [...rows.values()].reverse().slice(offset, offset + limit).map(toDto);
    },
    async findById(id) {
      return rows.has(id) ? toDto(rows.get(id)) : null;
    },
    async findByIds(ids) {
      return ids.filter((id) => rows.has(id)).map((id) => toDto(rows.get(id)));
    },
    async create({ species, nickname, level, notes, isFavorite }) {
      sequence += 1;
      const now = new Date();
      rows.set(sequence, {
        id: sequence,
        species,
        nickname,
        level,
        notes,
        isFavorite,
        createdAt: now,
        updatedAt: now,
      });
      return toDto(rows.get(sequence));
    },
    async update(id, changes) {
      if (!rows.has(id)) return null;
      const defined = Object.fromEntries(Object.entries(changes).filter(([, value]) => value !== undefined));
      Object.assign(rows.get(id), defined, { updatedAt: new Date() });
      return toDto(rows.get(id));
    },
    async remove(id) {
      return rows.delete(id);
    },
  };
}

function buildTestApp({ repository = createInMemoryRepository(), pokemonService, checkDatabase } = {}) {
  const fakePokemonService = pokemonService ?? createFakePokemonService();
  const collectionService = createCollectionService({
    collectionRepository: repository,
    pokemonService: fakePokemonService,
  });

  const app = createApp({
    config: testConfig,
    logger: createLogger({ level: 'silent' }),
    services: {
      pokemonService: fakePokemonService,
      collectionService,
      checkDatabase: checkDatabase ?? (async () => {}),
    },
  });

  return { app, repository };
}

module.exports = { buildTestApp, pokemonFixture, createInMemoryRepository };
