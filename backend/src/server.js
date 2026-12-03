const { loadAppConfig } = require('./config/env');
const { createLogger } = require('./shared/logger');
const { createContainer } = require('./container');
const { createApp } = require('./app');

const SHUTDOWN_TIMEOUT_MS = 10_000;

async function main() {
  const config = loadAppConfig();
  const logger = createLogger({ level: config.logLevel });
  const container = createContainer({ config, logger });

  try {
    await container.assertSchemaReady();
  } catch (error) {
    await container.close();
    throw error;
  }

  const app = createApp({ config, logger, services: container.services });
  const server = app.listen(config.port, config.host, () => {
    logger.info({ host: config.host, port: config.port, env: config.env }, 'pokedex api listening');
  });

  server.requestTimeout = 30_000;
  server.headersTimeout = 20_000;
  server.keepAliveTimeout = 5000;

  let shuttingDown = false;
  async function shutdown(signal) {
    if (shuttingDown) return;
    shuttingDown = true;
    logger.info({ signal }, 'shutting down');

    const forceExit = setTimeout(() => {
      logger.error('shutdown timed out');
      process.exit(1);
    }, SHUTDOWN_TIMEOUT_MS);
    forceExit.unref();

    server.close(async () => {
      await container.close().catch((error) => logger.error({ err: error }, 'failed to close pool'));
      clearTimeout(forceExit);
      process.exit(0);
    });
    server.closeIdleConnections();
  }

  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
  process.on('unhandledRejection', (reason) => {
    logger.fatal({ err: reason }, 'unhandled rejection');
    shutdown('unhandledRejection');
  });
}

main().catch((error) => {
  process.stderr.write(`Falha ao iniciar a API: ${error.message}\n`);
  process.exit(1);
});
