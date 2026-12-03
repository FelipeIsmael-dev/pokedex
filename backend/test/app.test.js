const { describe, it } = require('node:test');
const assert = require('node:assert/strict');
const request = require('supertest');
const { buildTestApp, pokemonFixture } = require('./helpers');

describe('app', () => {
  it('sets security headers and disables caching', async () => {
    const { app } = buildTestApp();
    const res = await request(app).get('/api/my-pokemons');

    assert.equal(res.headers['x-powered-by'], undefined);
    assert.equal(res.headers['x-content-type-options'], 'nosniff');
    assert.equal(res.headers['cache-control'], 'no-store');
    assert.ok(res.headers['content-security-policy']);
    assert.ok(res.headers['ratelimit-policy']);
  });

  it('only allows configured CORS origins', async () => {
    const { app } = buildTestApp();

    const allowed = await request(app).get('/api/my-pokemons').set('Origin', 'http://localhost:8080');
    assert.equal(allowed.headers['access-control-allow-origin'], 'http://localhost:8080');

    const denied = await request(app).get('/api/my-pokemons').set('Origin', 'https://evil.example');
    assert.equal(denied.headers['access-control-allow-origin'], undefined);
  });

  it('returns a JSON 404 for unknown routes', async () => {
    const { app } = buildTestApp();
    const res = await request(app).get('/api/unknown');

    assert.equal(res.status, 404);
    assert.deepEqual(res.body, { error: 'Rota não encontrada.', code: 'NOT_FOUND' });
  });

  it('reports database health', async () => {
    const up = buildTestApp();
    assert.deepEqual((await request(up.app).get('/health')).body, { status: 'ok', database: 'up' });

    const down = buildTestApp({ checkDatabase: async () => { throw new Error('down'); } });
    const res = await request(down.app).get('/health');
    assert.equal(res.status, 503);
    assert.equal(res.body.database, 'down');
  });

  it('hides internal error details', async () => {
    const { app } = buildTestApp({
      pokemonService: { search: async () => { throw new Error('connection string postgres://secret'); } },
    });
    const res = await request(app).get('/api/pokemons/search/pikachu');

    assert.equal(res.status, 500);
    assert.deepEqual(res.body, { error: 'Erro interno no servidor.', code: 'INTERNAL_ERROR' });
  });

  describe('GET /api/pokemons/search/:nameOrId', () => {
    it('normalizes the lookup and returns the validated pokemon', async () => {
      let received;
      const { app } = buildTestApp({
        pokemonService: { search: async (value) => { received = value; return pokemonFixture(); } },
      });

      const res = await request(app).get('/api/pokemons/search/%20PIKACHU%20');

      assert.equal(res.status, 200);
      assert.equal(received, 'pikachu');
      assert.equal(res.body.name, 'pikachu');
    });

    it('strips leading zeros from numeric ids', async () => {
      let received;
      const { app } = buildTestApp({
        pokemonService: { search: async (value) => { received = value; return pokemonFixture(); } },
      });

      await request(app).get('/api/pokemons/search/025');
      assert.equal(received, '25');
    });

    it('rejects unsafe or out-of-range lookups', async () => {
      const { app } = buildTestApp();
      for (const value of ['..%2F..%2Fetc', 'pika%20chu', 'a'.repeat(51), '0', '100001', 'pika_chu', '%3Cscript%3E']) {
        const res = await request(app).get(`/api/pokemons/search/${value}`);
        assert.equal(res.status, 400, value);
      }
    });
  });
});
