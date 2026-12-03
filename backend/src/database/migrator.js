const fs = require('node:fs/promises');
const path = require('node:path');
const crypto = require('node:crypto');

const MIGRATIONS_DIR = path.join(__dirname, 'migrations');
const MIGRATION_FILE = /^\d{3}_[a-z0-9_]+\.sql$/;
const ADVISORY_LOCK_KEY = 728_143_310;

function checksum(sql) {
  return crypto.createHash('sha256').update(sql).digest('hex');
}

async function readMigrations(directory) {
  const files = (await fs.readdir(directory)).filter((file) => MIGRATION_FILE.test(file)).sort();
  return Promise.all(
    files.map(async (file) => {
      const sql = (await fs.readFile(path.join(directory, file), 'utf8')).replace(/\r\n/g, '\n');
      return { version: file, sql, checksum: checksum(sql) };
    })
  );
}

async function ensureMigrationsTable(client, appUser, migrationUser) {
  await client.query(`
    CREATE TABLE IF NOT EXISTS pokedex.schema_migrations (
      version     varchar(255) PRIMARY KEY,
      checksum    char(64)     NOT NULL,
      applied_at  timestamptz  NOT NULL DEFAULT now()
    )
  `);

  if (appUser && appUser !== migrationUser) {
    await client.query(
      `REVOKE ALL ON TABLE pokedex.schema_migrations FROM ${client.escapeIdentifier(appUser)}`
    );
  }
}

async function applyMigration(client, migration) {
  await client.query('BEGIN');
  try {
    await client.query(migration.sql);
    await client.query(
      'INSERT INTO pokedex.schema_migrations (version, checksum) VALUES ($1, $2)',
      [migration.version, migration.checksum]
    );
    await client.query('COMMIT');
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  }
}

async function runMigrations({ pool, appUser, migrationUser, logger, directory = MIGRATIONS_DIR }) {
  const migrations = await readMigrations(directory);
  const client = await pool.connect();

  try {
    await client.query('SELECT pg_advisory_lock($1)', [ADVISORY_LOCK_KEY]);
    await ensureMigrationsTable(client, appUser, migrationUser);

    const { rows } = await client.query('SELECT version, checksum FROM pokedex.schema_migrations');
    const applied = new Map(rows.map((row) => [row.version, row.checksum]));
    const pending = [];

    for (const migration of migrations) {
      const appliedChecksum = applied.get(migration.version);
      if (appliedChecksum === undefined) {
        pending.push(migration);
      } else if (appliedChecksum !== migration.checksum) {
        throw new Error(`A migração ${migration.version} foi alterada depois de aplicada.`);
      }
    }

    for (const migration of pending) {
      await applyMigration(client, migration);
      logger.info({ version: migration.version }, 'migration applied');
    }

    return pending.map((migration) => migration.version);
  } finally {
    await client.query('SELECT pg_advisory_unlock($1)', [ADVISORY_LOCK_KEY]).catch(() => {});
    client.release();
  }
}

module.exports = { runMigrations };
