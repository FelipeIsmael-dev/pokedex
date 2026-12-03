const { Router } = require('express');
const { validate } = require('../../shared/middlewares/validate');
const { searchParamsSchema } = require('./pokemon.schemas');
const { createPokemonController } = require('./pokemon.controller');

function createPokemonRouter({ pokemonService }) {
  const controller = createPokemonController({ pokemonService });
  const router = Router();

  router.get('/search/:nameOrId', validate({ params: searchParamsSchema }), controller.search);

  return router;
}

module.exports = { createPokemonRouter };
