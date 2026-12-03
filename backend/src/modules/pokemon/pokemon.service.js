function createPokemonService({ pokeApiClient }) {
  async function search(nameOrId) {
    return pokeApiClient.getPokemon(nameOrId);
  }

  return { search };
}

module.exports = { createPokemonService };
