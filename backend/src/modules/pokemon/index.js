const { createPokeApiClient } = require('./pokeapi.client');
const { createPokemonService } = require('./pokemon.service');
const { createPokemonRouter } = require('./pokemon.routes');

function createPokemonModule({ config, fetchImpl }) {
  const pokeApiClient = createPokeApiClient({ ...config.pokeApi, fetchImpl });
  const pokemonService = createPokemonService({ pokeApiClient });
  return { pokemonService };
}

module.exports = { createPokemonModule, createPokemonRouter, createPokemonService };
