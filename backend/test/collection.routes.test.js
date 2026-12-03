const { describe, it, beforeEach } = require('node:test');
const assert = require('node:assert/strict');
const request = require('supertest');
const { buildTestApp } = require('./helpers');

const BASE = '/api/my-pokemons';

async function capture(app, body) {
  return request(app).post(BASE).send(body);
}

describe('collection routes', () => {
  let app;

  beforeEach(() => {
    ({ app } = buildTestApp());
  });

  describe('POST /api/my-pokemons', () => {
    it('captures a pokemon and returns the validated DTO', async () => {
      const res = await capture(app, {
        nameOrId: '  Pikachu ',
        nickname: '  Faísca ',
        level: 50,
        notes: ' Rápido ',
      });

      assert.equal(res.status, 201);
      assert.equal(res.body.id, 1);
      assert.equal(res.body.pokemonId, 25);
      assert.equal(res.body.nickname, 'Faísca');
      assert.equal(res.body.notes, 'Rápido');
      assert.deepEqual(res.body.types, ['electric']);
      assert.equal(res.body.stats.speed, 90);
      assert.match(res.body.createdAt, /^\d{4}-\d{2}-\d{2}T/);
    });

    it('accepts pokemonId and defaults notes to an empty string', async () => {
      const res = await capture(app, { pokemonId: 6, nickname: 'Brasa', level: 36 });

      assert.equal(res.status, 201);
      assert.equal(res.body.name, 'charizard');
      assert.equal(res.body.notes, '');
      assert.equal(res.body.isFavorite, false);
    });

    it('accepts isFavorite on capture and rejects non-boolean values', async () => {
      const favorite = await capture(app, { nameOrId: 'pikachu', nickname: 'A', level: 1, isFavorite: true });
      assert.equal(favorite.status, 201);
      assert.equal(favorite.body.isFavorite, true);

      const invalid = await capture(app, { nameOrId: 'pikachu', nickname: 'A', level: 1, isFavorite: 'true' });
      assert.equal(invalid.status, 400);
      assert.equal(invalid.body.details[0].field, 'body.isFavorite');
    });

    const invalidBodies = [
      ['missing lookup', { nickname: 'A', level: 1 }, 'body.nameOrId'],
      ['both lookups', { pokemonId: 25, nameOrId: 'pikachu', nickname: 'A', level: 1 }, 'body.nameOrId'],
      ['blank nickname', { nameOrId: 'pikachu', nickname: '   ', level: 1 }, 'body.nickname'],
      ['long nickname', { nameOrId: 'pikachu', nickname: 'x'.repeat(31), level: 1 }, 'body.nickname'],
      ['control char nickname', { nameOrId: 'pikachu', nickname: 'a\u0007b', level: 1 }, 'body.nickname'],
      ['string level', { nameOrId: 'pikachu', nickname: 'A', level: '10' }, 'body.level'],
      ['decimal level', { nameOrId: 'pikachu', nickname: 'A', level: 1.5 }, 'body.level'],
      ['level above range', { nameOrId: 'pikachu', nickname: 'A', level: 101 }, 'body.level'],
      ['long notes', { nameOrId: 'pikachu', nickname: 'A', level: 1, notes: 'x'.repeat(501) }, 'body.notes'],
      ['path traversal lookup', { nameOrId: '../../etc', nickname: 'A', level: 1 }, 'body.nameOrId'],
      ['sql-like lookup', { nameOrId: "pikachu' OR 1=1 --", nickname: 'A', level: 1 }, 'body.nameOrId'],
      ['unknown field', { nameOrId: 'pikachu', nickname: 'A', level: 1, isAdmin: true }, 'body'],
    ];

    for (const [label, body, field] of invalidBodies) {
      it(`rejects ${label}`, async () => {
        const res = await capture(app, body);

        assert.equal(res.status, 400);
        assert.equal(res.body.code, 'VALIDATION_ERROR');
        assert.equal(typeof res.body.error, 'string');
        assert.ok(res.body.details.some((detail) => detail.field === field), JSON.stringify(res.body));
      });
    }

    it('rejects __proto__ keys', async () => {
      const res = await request(app)
        .post(BASE)
        .set('Content-Type', 'application/json')
        .send('{"nameOrId":"pikachu","nickname":"A","level":1,"__proto__":{"polluted":true}}');

      assert.equal(res.status, 400);
      assert.equal({}.polluted, undefined);
    });

    it('rejects non-JSON content types', async () => {
      const res = await request(app).post(BASE).set('Content-Type', 'text/plain').send('nickname=A');

      assert.equal(res.status, 415);
      assert.equal(res.body.code, 'UNSUPPORTED_MEDIA_TYPE');
    });

    it('rejects malformed JSON', async () => {
      const res = await request(app).post(BASE).set('Content-Type', 'application/json').send('{"nickname":');

      assert.equal(res.status, 400);
      assert.equal(res.body.code, 'INVALID_JSON');
    });

    it('rejects payloads over the body limit', async () => {
      const res = await capture(app, { nameOrId: 'pikachu', nickname: 'A', level: 1, notes: 'x'.repeat(20_000) });

      assert.equal(res.status, 413);
    });

    it('propagates PokeAPI not found errors', async () => {
      const res = await capture(app, { nameOrId: 'missingno', nickname: 'A', level: 1 });

      assert.equal(res.status, 404);
      assert.match(res.body.error, /missingno/);
    });
  });

  describe('GET /api/my-pokemons', () => {
    it('lists newest first and supports pagination', async () => {
      await capture(app, { nameOrId: 'pikachu', nickname: 'Um', level: 10 });
      await capture(app, { nameOrId: 'charizard', nickname: 'Dois', level: 20 });

      const all = await request(app).get(BASE);
      assert.equal(all.status, 200);
      assert.deepEqual(all.body.map((p) => p.nickname), ['Dois', 'Um']);

      const page = await request(app).get(BASE).query({ limit: 1, offset: 1 });
      assert.deepEqual(page.body.map((p) => p.nickname), ['Um']);
    });

    it('rejects invalid pagination and unknown query params', async () => {
      assert.equal((await request(app).get(`${BASE}?limit=0`)).status, 400);
      assert.equal((await request(app).get(`${BASE}?limit=abc`)).status, 400);
      assert.equal((await request(app).get(`${BASE}?offset=-1`)).status, 400);
      assert.equal((await request(app).get(`${BASE}?sort=name`)).status, 400);
    });
  });

  describe('GET/PUT/DELETE /api/my-pokemons/:id', () => {
    it('rejects malformed ids', async () => {
      for (const id of ['abc', '0', '-1', '1.5', '99999999999', '1;DROP TABLE x']) {
        const res = await request(app).get(`${BASE}/${encodeURIComponent(id)}`);
        assert.equal(res.status, 400, id);
      }
    });

    it('returns 404 for missing records', async () => {
      assert.equal((await request(app).get(`${BASE}/42`)).status, 404);
      assert.equal((await request(app).put(`${BASE}/42`).send({ nickname: 'A', level: 1 })).status, 404);
      assert.equal((await request(app).delete(`${BASE}/42`)).status, 404);
    });

    it('updates and deletes a captured pokemon', async () => {
      await capture(app, { nameOrId: 'pikachu', nickname: 'Faísca', level: 50 });

      const updated = await request(app)
        .put(`${BASE}/1`)
        .send({ nickname: 'Faísca II', level: 55, notes: 'Novo set' });
      assert.equal(updated.status, 200);
      assert.equal(updated.body.nickname, 'Faísca II');
      assert.equal(updated.body.level, 55);

      const fetched = await request(app).get(`${BASE}/1`);
      assert.equal(fetched.body.notes, 'Novo set');

      const removed = await request(app).delete(`${BASE}/1`);
      assert.equal(removed.status, 204);
      assert.equal(removed.text, '');
      assert.equal((await request(app).get(`${BASE}/1`)).status, 404);
    });

    it('partially updates with PATCH, keeping the other fields', async () => {
      await capture(app, { nameOrId: 'pikachu', nickname: 'Faísca', level: 50, notes: 'Rápido' });

      const favorited = await request(app).patch(`${BASE}/1`).send({ isFavorite: true });
      assert.equal(favorited.status, 200);
      assert.equal(favorited.body.isFavorite, true);
      assert.equal(favorited.body.nickname, 'Faísca');
      assert.equal(favorited.body.level, 50);
      assert.equal(favorited.body.notes, 'Rápido');

      const leveled = await request(app).patch(`${BASE}/1`).send({ level: 51 });
      assert.equal(leveled.body.level, 51);
      assert.equal(leveled.body.isFavorite, true);
    });

    it('validates PATCH bodies', async () => {
      await capture(app, { nameOrId: 'pikachu', nickname: 'Faísca', level: 50 });

      assert.equal((await request(app).patch(`${BASE}/1`).send({})).status, 400);
      assert.equal((await request(app).patch(`${BASE}/1`).send({ level: 0 })).status, 400);
      assert.equal((await request(app).patch(`${BASE}/1`).send({ nickname: '  ' })).status, 400);
      assert.equal((await request(app).patch(`${BASE}/1`).send({ id: 2 })).status, 400);
      assert.equal((await request(app).patch(`${BASE}/9`).send({ isFavorite: true })).status, 404);
    });

    it('requires nickname and level on PUT', async () => {
      await capture(app, { nameOrId: 'pikachu', nickname: 'Faísca', level: 50 });

      const res = await request(app).put(`${BASE}/1`).send({ notes: 'só notas' });

      assert.equal(res.status, 400);
      const fields = res.body.details.map((detail) => detail.field);
      assert.ok(fields.includes('body.nickname'));
      assert.ok(fields.includes('body.level'));
    });
  });

  describe('GET /api/my-pokemons/compare', () => {
    beforeEach(async () => {
      await capture(app, { nameOrId: 'pikachu', nickname: 'Faísca', level: 60 });
      await capture(app, { nameOrId: 'charizard', nickname: 'Brasa', level: 36 });
    });

    it('compares stats in the requested order', async () => {
      const res = await request(app).get(`${BASE}/compare?ids=2,1`);

      assert.equal(res.status, 200);
      assert.deepEqual(res.body.pokemons.map((p) => p.id), [2, 1]);

      const speed = res.body.comparison.find((row) => row.stat === 'speed');
      assert.equal(speed.max, 100);
      assert.deepEqual(
        speed.values.map((v) => [v.id, v.isHighest]),
        [[2, true], [1, false]]
      );
      assert.equal(res.body.levelComparison.max, 60);
      assert.equal(res.body.levelComparison.values.find((v) => v.id === 1).isHighest, true);
    });

    it('validates the ids list', async () => {
      for (const query of ['', '?ids=1', '?ids=1,1', '?ids=1,abc', '?ids=1,2,3,4,5,6,7', '?ids=1&ids=2']) {
        const res = await request(app).get(`${BASE}/compare${query}`);
        assert.equal(res.status, 400, query);
      }
    });

    it('reports missing ids', async () => {
      const res = await request(app).get(`${BASE}/compare?ids=1,9`);

      assert.equal(res.status, 404);
      assert.match(res.body.error, /9/);
    });
  });

  describe('output validation', () => {
    it('fails closed with 500 when the service returns an invalid shape', async () => {
      const { app: brokenApp, repository } = buildTestApp();
      repository.findById = async () => ({ id: 1, nickname: 'x', password: 'leak' });

      const res = await request(brokenApp).get(`${BASE}/1`);

      assert.equal(res.status, 500);
      assert.equal(res.body.code, 'INTERNAL_ERROR');
      assert.ok(!JSON.stringify(res.body).includes('leak'));
    });
  });
});
