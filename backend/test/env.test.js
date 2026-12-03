const { describe, it } = require('node:test');
const assert = require('node:assert/strict');
const { loadAppConfig, loadSetupConfig } = require('../src/config/env');

const baseEnv = { DB_USER: 'pokedex_app', DB_PASSWORD: 'secret-password' };

describe('environment config', () => {
  it('applies safe defaults', () => {
    const config = loadAppConfig(baseEnv);

    assert.equal(config.port, 3000);
    assert.equal(config.database.ssl, false);
    assert.equal(config.pokeApi.baseUrl, 'https://pokeapi.co/api/v2');
    assert.equal(config.corsOrigins, '*');
    assert.ok(Object.isFrozen(config));
  });

  it('treats empty variables as unset', () => {
    assert.equal(loadAppConfig({ ...baseEnv, PORT: '' }).port, 3000);
  });

  it('parses CORS origin lists', () => {
    const config = loadAppConfig({ ...baseEnv, CORS_ORIGINS: 'http://localhost:8080, https://app.example.com' });
    assert.deepEqual(config.corsOrigins, ['http://localhost:8080', 'https://app.example.com']);
  });

  it('rejects invalid values without echoing secrets', () => {
    const attempt = () =>
      loadAppConfig({
        DB_USER: 'Robert"); DROP TABLE',
        DB_PASSWORD: 'super-secret-value',
        PORT: '99999',
        DB_SSL: 'yes',
        POKEAPI_BASE_URL: 'http://pokeapi.co/api/v2',
        CORS_ORIGINS: 'https://app.example.com/path',
      });

    assert.throws(attempt, (error) => {
      assert.match(error.message, /DB_USER/);
      assert.match(error.message, /PORT/);
      assert.match(error.message, /DB_SSL/);
      assert.match(error.message, /POKEAPI_BASE_URL/);
      assert.match(error.message, /CORS_ORIGINS/);
      assert.doesNotMatch(error.message, /super-secret-value/);
      return true;
    });
  });

  it('requires strong, distinct passwords for database setup', () => {
    assert.throws(
      () =>
        loadSetupConfig({
          DB_USER: 'pokedex_app',
          DB_PASSWORD: 'short',
          DB_MIGRATION_USER: 'pokedex_owner',
          DB_MIGRATION_PASSWORD: 'long-enough-password',
          DB_ADMIN_PASSWORD: 'admin',
        }),
      /DB_PASSWORD/
    );
  });
});
