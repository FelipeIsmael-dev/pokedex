const { withTransaction } = require('../../database/transaction');
const { toCapturedPokemon } = require('./collection.mapper');

const DETAIL_COLUMNS = `
  id, pokemon_id, name, nickname, level, notes, sprite_url, artwork_url, height, weight,
  hp, attack, defense, special_attack, special_defense, speed, types, created_at, updated_at
`;

const SQL = {
  list: `
    SELECT ${DETAIL_COLUMNS}
      FROM pokedex.captured_pokemon_details
     ORDER BY created_at DESC, id DESC
     LIMIT $1 OFFSET $2
  `,
  findById: `
    SELECT ${DETAIL_COLUMNS}
      FROM pokedex.captured_pokemon_details
     WHERE id = $1
  `,
  findByIds: `
    SELECT ${DETAIL_COLUMNS}
      FROM pokedex.captured_pokemon_details
     WHERE id = ANY($1::integer[])
  `,
  upsertSpecies: `
    INSERT INTO pokedex.pokemon_species (
      id, name, height, weight, base_experience, sprite_url, artwork_url,
      hp, attack, defense, special_attack, special_defense, speed
    )
    VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
    ON CONFLICT (id) DO UPDATE SET
      name = EXCLUDED.name,
      height = EXCLUDED.height,
      weight = EXCLUDED.weight,
      base_experience = EXCLUDED.base_experience,
      sprite_url = EXCLUDED.sprite_url,
      artwork_url = EXCLUDED.artwork_url,
      hp = EXCLUDED.hp,
      attack = EXCLUDED.attack,
      defense = EXCLUDED.defense,
      special_attack = EXCLUDED.special_attack,
      special_defense = EXCLUDED.special_defense,
      speed = EXCLUDED.speed
  `,
  insertMissingTypes: `
    INSERT INTO pokedex.pokemon_types (name)
    SELECT DISTINCT input.name
      FROM unnest($1::varchar[]) AS input(name)
     WHERE NOT EXISTS (SELECT 1 FROM pokedex.pokemon_types t WHERE t.name = input.name)
    ON CONFLICT (name) DO NOTHING
  `,
  clearSpeciesTypes: `
    DELETE FROM pokedex.pokemon_species_types
     WHERE species_id = $1
  `,
  linkSpeciesTypes: `
    INSERT INTO pokedex.pokemon_species_types (species_id, type_id, slot)
    SELECT $1, t.id, input.slot
      FROM unnest($2::varchar[]) WITH ORDINALITY AS input(name, slot)
      JOIN pokedex.pokemon_types t ON t.name = input.name
  `,
  insertCapture: `
    INSERT INTO pokedex.captured_pokemons (species_id, nickname, level, notes)
    VALUES ($1, $2, $3, $4)
    RETURNING id
  `,
  updateCapture: `
    UPDATE pokedex.captured_pokemons
       SET nickname = $2, level = $3, notes = $4
     WHERE id = $1
    RETURNING id
  `,
  deleteCapture: `
    DELETE FROM pokedex.captured_pokemons
     WHERE id = $1
    RETURNING id
  `,
};

async function findById(db, id) {
  const { rows } = await db.query(SQL.findById, [id]);
  return rows[0] ? toCapturedPokemon(rows[0]) : null;
}

async function upsertSpecies(client, species) {
  await client.query(SQL.upsertSpecies, [
    species.pokemonId,
    species.name,
    species.height,
    species.weight,
    species.baseExperience,
    species.spriteUrl,
    species.artworkUrl,
    species.stats.hp,
    species.stats.attack,
    species.stats.defense,
    species.stats.specialAttack,
    species.stats.specialDefense,
    species.stats.speed,
  ]);
  await client.query(SQL.insertMissingTypes, [species.types]);
  await client.query(SQL.clearSpeciesTypes, [species.pokemonId]);
  await client.query(SQL.linkSpeciesTypes, [species.pokemonId, species.types]);
}

function createCollectionRepository({ pool }) {
  return {
    async list({ limit, offset }) {
      const { rows } = await pool.query(SQL.list, [limit, offset]);
      return rows.map(toCapturedPokemon);
    },

    async findById(id) {
      return findById(pool, id);
    },

    async findByIds(ids) {
      const { rows } = await pool.query(SQL.findByIds, [ids]);
      return rows.map(toCapturedPokemon);
    },

    async create({ species, nickname, level, notes }) {
      return withTransaction(pool, async (client) => {
        await upsertSpecies(client, species);
        const { rows } = await client.query(SQL.insertCapture, [species.pokemonId, nickname, level, notes]);
        return findById(client, rows[0].id);
      });
    },

    async update(id, { nickname, level, notes }) {
      return withTransaction(pool, async (client) => {
        const { rowCount } = await client.query(SQL.updateCapture, [id, nickname, level, notes]);
        return rowCount === 0 ? null : findById(client, id);
      });
    },

    async remove(id) {
      const { rowCount } = await pool.query(SQL.deleteCapture, [id]);
      return rowCount > 0;
    },
  };
}

module.exports = { createCollectionRepository };
