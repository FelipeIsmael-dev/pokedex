const { Router } = require('express');
const { validate } = require('../../shared/middlewares/validate');
const { idParamsSchema } = require('../../shared/validation');
const {
  captureBodySchema,
  updateBodySchema,
  patchBodySchema,
  listQuerySchema,
  compareQuerySchema,
} = require('./collection.schemas');
const { createCollectionController } = require('./collection.controller');

function createCollectionRouter({ collectionService }) {
  const controller = createCollectionController({ collectionService });
  const router = Router();

  router.get('/', validate({ query: listQuerySchema }), controller.list);
  router.get('/compare', validate({ query: compareQuerySchema }), controller.compare);
  router.get('/:id', validate({ params: idParamsSchema }), controller.getById);
  router.post('/', validate({ body: captureBodySchema }), controller.capture);
  router.put('/:id', validate({ params: idParamsSchema, body: updateBodySchema }), controller.update);
  router.patch('/:id', validate({ params: idParamsSchema, body: patchBodySchema }), controller.update);
  router.delete('/:id', validate({ params: idParamsSchema }), controller.remove);

  return router;
}

module.exports = { createCollectionRouter };
