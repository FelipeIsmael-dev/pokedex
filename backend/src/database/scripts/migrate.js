const { loadMigrationConfig } = require('../../config/env');
const { createLogger } = require('../../shared/logger');
const { createPool } = require('../pool');
const { runMigrations } = require('../migrator');

async function main() {
  const config = loadMigrationConfig();
  const logger = createLogger({ level: config.logLevel });
  const pool = createPool(
    { ...config.database, poolMax: 1, statementTimeoutMs: 60_000 },
    { logger, applicationName: 'pokedex-migrator' }
  );

  try {
    const applied = await runMigrations({
      pool,
      appUser: config.appUser,
      migrationUser: config.database.user,
      logger,
    });
    logger.info({ applied: applied.length }, applied.length ? 'migrations finished' : 'database already up to date');
  } finally {
    await pool.end();
  }
}

main().catch((error) => {
  process.stderr.write(`Falha ao executar as migrações: ${error.message}\n`);
  process.exitCode = 1;
});
