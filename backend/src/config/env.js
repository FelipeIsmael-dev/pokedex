const { z } = require('zod');

const booleanString = z.enum(['true', 'false']).transform((value) => value === 'true');
const port = z.coerce.number().int().min(1).max(65535);
const positiveInt = z.coerce.number().int().positive();
const requiredText = z.string().min(1);
const pgIdentifier = z
  .string()
  .regex(/^[a-z_][a-z0-9_]{0,62}$/, 'deve ser um identificador PostgreSQL em minúsculas');
const strongPassword = z.string().min(12, 'deve ter pelo menos 12 caracteres');

const corsOrigins = requiredText.transform((value, ctx) => {
  if (value.trim() === '*') return '*';

  const origins = value.split(',').map((origin) => origin.trim()).filter(Boolean);
  for (const origin of origins) {
    let parsed;
    try {
      parsed = new URL(origin);
    } catch {
      parsed = null;
    }
    if (!parsed || !['http:', 'https:'].includes(parsed.protocol) || parsed.origin !== origin) {
      ctx.addIssue({ code: 'custom', message: `origem inválida: ${origin}` });
      return z.NEVER;
    }
  }
  return origins;
});

const databaseSchema = z.object({
  DB_HOST: requiredText.default('localhost'),
  DB_PORT: port.default(5432),
  DB_NAME: pgIdentifier.default('pokedex'),
  DB_SSL: booleanString.default(false),
});

const appSchema = databaseSchema.extend({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  HOST: requiredText.default('0.0.0.0'),
  PORT: port.default(3000),
  LOG_LEVEL: z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).default('info'),
  CORS_ORIGINS: corsOrigins.default('*'),
  TRUST_PROXY: booleanString.default(false),
  RATE_LIMIT_WINDOW_MS: positiveInt.min(1000).default(900_000),
  RATE_LIMIT_MAX: positiveInt.default(300),
  POKEAPI_BASE_URL: z.url({ protocol: /^https$/ }).default('https://pokeapi.co/api/v2'),
  POKEAPI_TIMEOUT_MS: positiveInt.max(60_000).default(8000),
  DB_USER: pgIdentifier,
  DB_PASSWORD: requiredText,
  DB_POOL_MAX: positiveInt.max(100).default(10),
  DB_STATEMENT_TIMEOUT_MS: positiveInt.max(60_000).default(5000),
});

const migrationSchema = databaseSchema.extend({
  LOG_LEVEL: z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).default('info'),
  DB_USER: pgIdentifier,
  DB_MIGRATION_USER: pgIdentifier,
  DB_MIGRATION_PASSWORD: requiredText,
});

const setupSchema = migrationSchema.extend({
  DB_PASSWORD: strongPassword,
  DB_MIGRATION_PASSWORD: strongPassword,
  DB_ADMIN_USER: requiredText.default('postgres'),
  DB_ADMIN_PASSWORD: requiredText,
  DB_ADMIN_DATABASE: requiredText.default('postgres'),
});

function withoutEmptyValues(env) {
  return Object.fromEntries(
    Object.entries(env).filter(([, value]) => value !== undefined && value !== '')
  );
}

function parseEnv(schema, env) {
  const result = schema.safeParse(withoutEmptyValues(env));
  if (!result.success) {
    const problems = result.error.issues
      .map((issue) => `  - ${issue.path.join('.') || 'env'}: ${issue.message}`)
      .join('\n');
    throw new Error(`Configuração de ambiente inválida:\n${problems}`);
  }
  return result.data;
}

function databaseConnection(env, user, password) {
  return {
    host: env.DB_HOST,
    port: env.DB_PORT,
    database: env.DB_NAME,
    ssl: env.DB_SSL,
    user,
    password,
  };
}

function loadAppConfig(env = process.env) {
  const parsed = parseEnv(appSchema, env);
  return Object.freeze({
    env: parsed.NODE_ENV,
    host: parsed.HOST,
    port: parsed.PORT,
    logLevel: parsed.LOG_LEVEL,
    corsOrigins: parsed.CORS_ORIGINS,
    trustProxy: parsed.TRUST_PROXY,
    rateLimit: { windowMs: parsed.RATE_LIMIT_WINDOW_MS, max: parsed.RATE_LIMIT_MAX },
    pokeApi: { baseUrl: parsed.POKEAPI_BASE_URL, timeoutMs: parsed.POKEAPI_TIMEOUT_MS },
    database: {
      ...databaseConnection(parsed, parsed.DB_USER, parsed.DB_PASSWORD),
      poolMax: parsed.DB_POOL_MAX,
      statementTimeoutMs: parsed.DB_STATEMENT_TIMEOUT_MS,
    },
  });
}

function loadMigrationConfig(env = process.env) {
  const parsed = parseEnv(migrationSchema, env);
  return Object.freeze({
    logLevel: parsed.LOG_LEVEL,
    appUser: parsed.DB_USER,
    database: databaseConnection(parsed, parsed.DB_MIGRATION_USER, parsed.DB_MIGRATION_PASSWORD),
  });
}

function loadSetupConfig(env = process.env) {
  const parsed = parseEnv(setupSchema, env);
  return Object.freeze({
    logLevel: parsed.LOG_LEVEL,
    databaseName: parsed.DB_NAME,
    admin: {
      host: parsed.DB_HOST,
      port: parsed.DB_PORT,
      ssl: parsed.DB_SSL,
      user: parsed.DB_ADMIN_USER,
      password: parsed.DB_ADMIN_PASSWORD,
      database: parsed.DB_ADMIN_DATABASE,
    },
    owner: { user: parsed.DB_MIGRATION_USER, password: parsed.DB_MIGRATION_PASSWORD },
    app: { user: parsed.DB_USER, password: parsed.DB_PASSWORD },
  });
}

module.exports = { loadAppConfig, loadMigrationConfig, loadSetupConfig };
