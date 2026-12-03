const pino = require('pino');

function createLogger({ level = 'info' } = {}) {
  return pino({
    level,
    base: undefined,
    redact: {
      paths: [
        'password',
        '*.password',
        'config.database.password',
        'req.headers.authorization',
        'req.headers.cookie',
      ],
      censor: '[redacted]',
    },
  });
}

module.exports = { createLogger };
