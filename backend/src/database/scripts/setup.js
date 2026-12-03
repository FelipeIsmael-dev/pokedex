const { Client } = require('pg');
const { loadSetupConfig } = require('../../config/env');
const { createLogger } = require('../../shared/logger');

const ROLE_ATTRIBUTES = 'LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS';

function adminClient(config, database) {
  const { host, port, ssl, user, password } = config.admin;
  return new Client({
    host,
    port,
    user,
    password,
    database,
    ssl: ssl ? { rejectUnauthorized: true } : false,
    application_name: 'pokedex-setup',
  });
}

async function ensureRole(client, { user, password }) {
  const { rowCount } = await client.query('SELECT 1 FROM pg_roles WHERE rolname = $1', [user]);
  const role = client.escapeIdentifier(user);
  const secret = client.escapeLiteral(password);

  if (rowCount === 0) {
    await client.query(`CREATE ROLE ${role} WITH ${ROLE_ATTRIBUTES} PASSWORD ${secret}`);
    return 'created';
  }
  await client.query(`ALTER ROLE ${role} WITH ${ROLE_ATTRIBUTES} PASSWORD ${secret}`);
  return 'updated';
}

async function ensureDatabase(client, databaseName, owner) {
  const { rowCount } = await client.query('SELECT 1 FROM pg_database WHERE datname = $1', [databaseName]);
  if (rowCount > 0) return 'exists';

  await client.query(
    `CREATE DATABASE ${client.escapeIdentifier(databaseName)}
       OWNER ${client.escapeIdentifier(owner)}
       ENCODING 'UTF8'
       TEMPLATE template0`
  );
  return 'created';
}

async function configurePrivileges(client, { databaseName, owner, app }) {
  const db = client.escapeIdentifier(databaseName);
  const ownerRole = client.escapeIdentifier(owner);
  const appRole = client.escapeIdentifier(app);

  const statements = [
    `ALTER DATABASE ${db} OWNER TO ${ownerRole}`,
    `REVOKE ALL ON DATABASE ${db} FROM PUBLIC`,
    `GRANT CONNECT ON DATABASE ${db} TO ${ownerRole}, ${appRole}`,
    'REVOKE CREATE ON SCHEMA public FROM PUBLIC',
    `CREATE SCHEMA IF NOT EXISTS pokedex AUTHORIZATION ${ownerRole}`,
    `ALTER SCHEMA pokedex OWNER TO ${ownerRole}`,
    'REVOKE ALL ON SCHEMA pokedex FROM PUBLIC',
    `GRANT USAGE ON SCHEMA pokedex TO ${appRole}`,
    `ALTER DEFAULT PRIVILEGES FOR ROLE ${ownerRole} IN SCHEMA pokedex
       GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO ${appRole}`,
    `ALTER DEFAULT PRIVILEGES FOR ROLE ${ownerRole} IN SCHEMA pokedex
       GRANT USAGE, SELECT ON SEQUENCES TO ${appRole}`,
    `ALTER DEFAULT PRIVILEGES FOR ROLE ${ownerRole} IN SCHEMA pokedex
       REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC`,
  ];

  await client.query('BEGIN');
  try {
    for (const statement of statements) {
      await client.query(statement);
    }
    await client.query('COMMIT');
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  }
}

async function main() {
  const config = loadSetupConfig();
  const logger = createLogger({ level: config.logLevel });

  if (config.owner.user === config.app.user) {
    throw new Error('DB_USER e DB_MIGRATION_USER devem ser papéis diferentes.');
  }

  const server = adminClient(config, config.admin.database);
  await server.connect();
  try {
    logger.info({ role: config.owner.user, result: await ensureRole(server, config.owner) }, 'owner role');
    logger.info({ role: config.app.user, result: await ensureRole(server, config.app) }, 'app role');
    logger.info(
      { database: config.databaseName, result: await ensureDatabase(server, config.databaseName, config.owner.user) },
      'database'
    );
  } finally {
    await server.end();
  }

  const database = adminClient(config, config.databaseName);
  await database.connect();
  try {
    await configurePrivileges(database, {
      databaseName: config.databaseName,
      owner: config.owner.user,
      app: config.app.user,
    });
    logger.info('privileges configured');
  } finally {
    await database.end();
  }
}

main().catch((error) => {
  process.stderr.write(`Falha ao preparar o banco de dados: ${error.message}\n`);
  process.exitCode = 1;
});
