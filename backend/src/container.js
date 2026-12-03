const { createPool } = require('./database/pool');
const { createPokemonModule } = require('./modules/pokemon');
const { createCollectionModule } = require('./modules/collection');

const REQUIRED_RELATIONS = ['pokedex.captured_pokemons', 'pokedex.captured_pokemon_details'];

function createContainer({ config, logger }) {
  const pool = createPool(config.database, { logger });
  const { pokemonService } = createPokemonModule({ config });
  const { collectionService } = createCollectionModule({ pool, pokemonService });

  async function checkDatabase() {
    await pool.query('SELECT 1');
  }

  async function assertSchemaReady() {
    const { rows } = await pool.query(
      'SELECT name FROM unnest($1::text[]) AS name WHERE to_regclass(name) IS NULL',
      [REQUIRED_RELATIONS]
    );
    if (rows.length > 0) {
      throw new Error('O schema do banco não está criado. Execute "npm run db:migrate".');
    }
  }

  return {
    services: { pokemonService, collectionService, checkDatabase },
    assertSchemaReady,
    close: () => pool.end(),
  };
}

module.exports = { createContainer };
