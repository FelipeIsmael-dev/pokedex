const { send } = require('../../shared/http/respond');
const { pokemonSchema } = require('./pokemon.schemas');

function createPokemonController({ pokemonService }) {
  async function search(req, res) {
    const pokemon = await pokemonService.search(req.validated.params.nameOrId);
    send(res, 200, pokemonSchema, pokemon);
  }

  return { search };
}

module.exports = { createPokemonController };
