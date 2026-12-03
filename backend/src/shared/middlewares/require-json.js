const { UnsupportedMediaTypeError } = require('../errors');

const METHODS_WITH_BODY = new Set(['POST', 'PUT', 'PATCH']);

function requireJson(req, res, next) {
  if (METHODS_WITH_BODY.has(req.method) && !req.is('application/json')) {
    return next(
      new UnsupportedMediaTypeError('Envie o corpo da requisição em JSON (Content-Type: application/json).')
    );
  }
  return next();
}

module.exports = { requireJson };
