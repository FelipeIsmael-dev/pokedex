const { Pool } = require('pg');

function createPool(
  { host, port, database, user, password, ssl, poolMax = 10, statementTimeoutMs = 5000 },
  { logger, applicationName = 'pokedex-api' } = {}
) {
  const pool = new Pool({
    host,
    port,
    database,
    user,
    password,
    ssl: ssl ? { rejectUnauthorized: true } : false,
    max: poolMax,
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 5000,
    statement_timeout: statementTimeoutMs,
    query_timeout: statementTimeoutMs + 1000,
    idle_in_transaction_session_timeout: 10_000,
    application_name: applicationName,
  });

  pool.on('error', (error) => {
    logger?.error({ err: error }, 'idle database client error');
  });

  return pool;
}

module.exports = { createPool };
