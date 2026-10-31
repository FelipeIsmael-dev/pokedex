const { Router } = require('express');
const { fetchPokemon, PokeApiError } = require('../services/pokeapi');

const router = Router();

// GET /api/pokemons/search/:nameOrId
router.get('/search/:nameOrId', async (req, res, next) => {
  try {
    const pokemon = await fetchPokemon(req.params.nameOrId);
    res.json(pokemon);
  } catch (err) {
    if (err instanceof PokeApiError) {
      return res.status(err.status).json({ error: err.message });
    }
    next(err);
  }
});

module.exports = router;
