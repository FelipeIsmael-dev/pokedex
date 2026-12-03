const { NotFoundError } = require('../../shared/errors');
const { buildComparison } = require('./comparison');

const NOT_FOUND_MESSAGE = 'Pokémon não encontrado na coleção.';

function createCollectionService({ collectionRepository, pokemonService }) {
  async function list(pagination) {
    return collectionRepository.list(pagination);
  }

  async function getById(id) {
    const pokemon = await collectionRepository.findById(id);
    if (!pokemon) throw new NotFoundError(NOT_FOUND_MESSAGE);
    return pokemon;
  }

  async function capture({ lookup, nickname, level, notes, isFavorite }) {
    const species = await pokemonService.search(lookup);
    return collectionRepository.create({ species, nickname, level, notes, isFavorite });
  }

  async function update(id, changes) {
    const pokemon = await collectionRepository.update(id, changes);
    if (!pokemon) throw new NotFoundError(NOT_FOUND_MESSAGE);
    return pokemon;
  }

  async function remove(id) {
    const removed = await collectionRepository.remove(id);
    if (!removed) throw new NotFoundError(NOT_FOUND_MESSAGE);
  }

  async function compare(ids) {
    const found = await collectionRepository.findByIds(ids);
    const byId = new Map(found.map((pokemon) => [pokemon.id, pokemon]));
    const missing = ids.filter((id) => !byId.has(id));

    if (missing.length > 0) {
      throw new NotFoundError(`Pokémons não encontrados na coleção: ${missing.join(', ')}.`);
    }

    return buildComparison(ids.map((id) => byId.get(id)));
  }

  return { list, getById, capture, update, remove, compare };
}

module.exports = { createCollectionService };
