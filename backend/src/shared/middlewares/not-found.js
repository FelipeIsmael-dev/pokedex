const { NotFoundError } = require('../errors');

function notFound(req, res, next) {
  next(new NotFoundError('Rota não encontrada.'));
}

module.exports = { notFound };
