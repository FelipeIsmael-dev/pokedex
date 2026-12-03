const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const { rateLimit } = require('express-rate-limit');

const { requireJson } = require('./shared/middlewares/require-json');
const { noStore } = require('./shared/middlewares/no-store');
const { notFound } = require('./shared/middlewares/not-found');
const { createErrorHandler } = require('./shared/middlewares/error-handler');
const { createHealthRouter } = require('./modules/health/health.routes');
const { createPokemonRouter } = require('./modules/pokemon');
const { createCollectionRouter } = require('./modules/collection');

const BODY_LIMIT = '10kb';

function createCorsMiddleware(origins) {
  return cors({
    origin: origins,
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'],
    allowedHeaders: ['Content-Type'],
    maxAge: 600,
  });
}

function createRateLimiter({ windowMs, max }) {
  return rateLimit({
    windowMs,
    limit: max,
    standardHeaders: 'draft-8',
    legacyHeaders: false,
    message: { error: 'Muitas requisições. Tente novamente mais tarde.', code: 'RATE_LIMITED' },
  });
}

function createApp({ config, logger, services }) {
  const app = express();

  app.disable('x-powered-by');
  app.set('trust proxy', config.trustProxy);
  app.set('query parser', 'simple');

  app.use(helmet());
  app.use(createCorsMiddleware(config.corsOrigins));
  app.use(noStore);

  app.use('/health', createHealthRouter({ checkDatabase: services.checkDatabase }));

  app.use('/api', createRateLimiter(config.rateLimit));
  app.use(requireJson);
  app.use(express.json({ limit: BODY_LIMIT, strict: true, type: 'application/json' }));

  app.use('/api/pokemons', createPokemonRouter({ pokemonService: services.pokemonService }));
  app.use('/api/my-pokemons', createCollectionRouter({ collectionService: services.collectionService }));

  app.use(notFound);
  app.use(createErrorHandler(logger));

  return app;
}

module.exports = { createApp };
