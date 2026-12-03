class AppError extends Error {
  constructor(status, code, message, { details, cause } = {}) {
    super(message, cause ? { cause } : undefined);
    this.name = new.target.name;
    this.status = status;
    this.code = code;
    this.details = details;
  }
}

class ValidationError extends AppError {
  constructor(details) {
    super(400, 'VALIDATION_ERROR', details[0]?.message ?? 'Dados de entrada inválidos.', {
      details,
    });
  }
}

class NotFoundError extends AppError {
  constructor(message) {
    super(404, 'NOT_FOUND', message);
  }
}

class ConflictError extends AppError {
  constructor(message) {
    super(409, 'CONFLICT', message);
  }
}

class UnsupportedMediaTypeError extends AppError {
  constructor(message) {
    super(415, 'UNSUPPORTED_MEDIA_TYPE', message);
  }
}

class BadGatewayError extends AppError {
  constructor(message, options) {
    super(502, 'BAD_GATEWAY', message, options);
  }
}

class ServiceUnavailableError extends AppError {
  constructor(message, options) {
    super(503, 'SERVICE_UNAVAILABLE', message, options);
  }
}

class GatewayTimeoutError extends AppError {
  constructor(message, options) {
    super(504, 'GATEWAY_TIMEOUT', message, options);
  }
}

module.exports = {
  AppError,
  ValidationError,
  NotFoundError,
  ConflictError,
  UnsupportedMediaTypeError,
  BadGatewayError,
  ServiceUnavailableError,
  GatewayTimeoutError,
};
