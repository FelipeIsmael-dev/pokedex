const { send } = require('../../shared/http/respond');
const {
  capturedPokemonSchema,
  capturedPokemonListSchema,
  comparisonSchema,
} = require('./collection.schemas');

function createCollectionController({ collectionService }) {
  return {
    async list(req, res) {
      send(res, 200, capturedPokemonListSchema, await collectionService.list(req.validated.query));
    },

    async getById(req, res) {
      send(res, 200, capturedPokemonSchema, await collectionService.getById(req.validated.params.id));
    },

    async capture(req, res) {
      send(res, 201, capturedPokemonSchema, await collectionService.capture(req.validated.body));
    },

    async update(req, res) {
      const { params, body } = req.validated;
      send(res, 200, capturedPokemonSchema, await collectionService.update(params.id, body));
    },

    async remove(req, res) {
      await collectionService.remove(req.validated.params.id);
      res.status(204).end();
    },

    async compare(req, res) {
      send(res, 200, comparisonSchema, await collectionService.compare(req.validated.query.ids));
    },
  };
}

module.exports = { createCollectionController };
