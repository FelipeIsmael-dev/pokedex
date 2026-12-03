const { DatabaseError } = require('pg');
const { AppError } = require('../errors');

const BODY_PARSER_ERRORS = {
  'entity.parse.failed': [400, 'INVALID_JSON', 'O corpo da requisição não é um JSON válido.'],
  'entity.too.large': [413, 'PAYLOAD_TOO_LARGE', 'O corpo da requisição excede o tamanho permitido.'],
  'encoding.unsupported': [415, 'UNSUPPORTED_MEDIA_TYPE', 'Codificação do corpo não suportada.'],
  'charset.unsupported': [415, 'UNSUPPORTED_MEDIA_TYPE', 'Charset do corpo não suportado.'],
};

const DATABASE_ERRORS = {
  23505: [409, 'CONFLICT', 'O registro já existe.'],
  23503: [409, 'CONFLICT', 'O registro está relacionado a outros dados.'],
  23502: [400, 'CONSTRAINT_VIOLATION', 'Os dados enviados violam as regras do banco de dados.'],
  23514: [400, 'CONSTRAINT_VIOLATION', 'Os dados enviados violam as regras do banco de dados.'],
  22001: [400, 'CONSTRAINT_VIOLATION', 'Os dados enviados violam as regras do banco de dados.'],
  22003: [400, 'CONSTRAINT_VIOLATION', 'Os dados enviados violam as regras do banco de dados.'],
  57014: [503, 'SERVICE_UNAVAILABLE', 'O banco de dados demorou demais para responder.'],
};

const CONNECTION_ERROR_CODES = new Set(['ECONNREFUSED', 'ECONNRESET', 'ETIMEDOUT', 'ENOTFOUND', '57P01', '57P03', '53300']);

function toHttpError(error) {
  if (error instanceof AppError) {
    return { status: error.status, code: error.code, message: error.message, details: error.details };
  }

  const bodyParserError = BODY_PARSER_ERRORS[error?.type];
  if (bodyParserError) {
    const [status, code, message] = bodyParserError;
    return { status, code, message };
  }

  if (error instanceof DatabaseError && DATABASE_ERRORS[error.code]) {
    const [status, code, message] = DATABASE_ERRORS[error.code];
    return { status, code, message };
  }

  if (CONNECTION_ERROR_CODES.has(error?.code) || /timeout exceeded when trying to connect/i.test(error?.message)) {
    return { status: 503, code: 'SERVICE_UNAVAILABLE', message: 'Banco de dados indisponível no momento.' };
  }

  return { status: 500, code: 'INTERNAL_ERROR', message: 'Erro interno no servidor.' };
}

function createErrorHandler(logger) {
  return (error, req, res, next) => {
    if (res.headersSent) return next(error);

    const { status, code, message, details } = toHttpError(error);

    if (status >= 500) {
      logger.error({ err: error, method: req.method, path: req.path, status }, 'request failed');
    }

    const body = { error: message, code };
    if (details) body.details = details;
    return res.status(status).json(body);
  };
}

module.exports = { createErrorHandler };
