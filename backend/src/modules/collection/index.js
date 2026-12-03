const { createCollectionRepository } = require('./collection.repository');
const { createCollectionService } = require('./collection.service');
const { createCollectionRouter } = require('./collection.routes');

function createCollectionModule({ pool, pokemonService }) {
  const collectionRepository = createCollectionRepository({ pool });
  const collectionService = createCollectionService({ collectionRepository, pokemonService });
  return { collectionService };
}

module.exports = { createCollectionModule, createCollectionRouter, createCollectionService };
