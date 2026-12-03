const { describe, it } = require('node:test');
const assert = require('node:assert/strict');
const { createPokeApiClient } = require('../src/modules/pokemon/pokeapi.client');

const SPRITE = 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/6.png';
const ARTWORK = 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/6.png';

function rawCharizard(overrides = {}) {
  return {
    id: 6,
    name: 'charizard',
    height: 17,
    weight: 905,
    base_experience: 267,
    types: [
      { slot: 2, type: { name: 'flying' } },
      { slot: 1, type: { name: 'fire' } },
    ],
    abilities: [{ ability: { name: 'blaze' } }, { ability: { name: 'solar-power' } }],
    stats: [
      { base_stat: 78, stat: { name: 'hp' } },
      { base_stat: 84, stat: { name: 'attack' } },
      { base_stat: 78, stat: { name: 'defense' } },
      { base_stat: 109, stat: { name: 'special-attack' } },
      { base_stat: 85, stat: { name: 'special-defense' } },
      { base_stat: 100, stat: { name: 'speed' } },
    ],
    sprites: { front_default: SPRITE, other: { 'official-artwork': { front_default: ARTWORK } } },
    moves: new Array(50).fill({ move: { name: 'tackle' } }),
    ...overrides,
  };
}

function jsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json' },
  });
}

function clientWith(fetchImpl) {
  return createPokeApiClient({ baseUrl: 'https://pokeapi.co/api/v2', timeoutMs: 1000, fetchImpl });
}

describe('PokeAPI client', () => {
  it('builds a safe URL and normalizes the payload', async () => {
    let requestedUrl;
    let requestOptions;
    const client = clientWith(async (url, options) => {
      requestedUrl = String(url);
      requestOptions = options;
      return jsonResponse(rawCharizard());
    });

    const pokemon = await client.getPokemon('charizard');

    assert.equal(requestedUrl, 'https://pokeapi.co/api/v2/pokemon/charizard');
    assert.equal(requestOptions.redirect, 'error');
    assert.ok(requestOptions.signal instanceof AbortSignal);
    assert.deepEqual(pokemon, {
      pokemonId: 6,
      name: 'charizard',
      height: 17,
      weight: 905,
      baseExperience: 267,
      types: ['fire', 'flying'],
      abilities: ['blaze', 'solar-power'],
      spriteUrl: SPRITE,
      artworkUrl: ARTWORK,
      stats: { hp: 78, attack: 84, defense: 78, specialAttack: 109, specialDefense: 85, speed: 100 },
    });
  });

  it('maps 404 to NotFoundError', async () => {
    const client = clientWith(async () => jsonResponse({}, 404));
    await assert.rejects(client.getPokemon('missingno'), { status: 404 });
  });

  it('maps upstream failures to 502', async () => {
    const client = clientWith(async () => jsonResponse({}, 500));
    await assert.rejects(client.getPokemon('pikachu'), { status: 502 });
  });

  it('maps network failures to 503 and timeouts to 504', async () => {
    await assert.rejects(
      clientWith(async () => { throw new TypeError('fetch failed'); }).getPokemon('pikachu'),
      { status: 503 }
    );

    const timeout = new DOMException('timed out', 'TimeoutError');
    await assert.rejects(
      clientWith(async () => { throw timeout; }).getPokemon('pikachu'),
      { status: 504 }
    );
  });

  it('rejects malformed JSON and unexpected shapes', async () => {
    await assert.rejects(
      clientWith(async () => new Response('<html>', { status: 200 })).getPokemon('pikachu'),
      { status: 502 }
    );
    await assert.rejects(
      clientWith(async () => jsonResponse({ id: 'x' })).getPokemon('pikachu'),
      { status: 502 }
    );
  });

  it('rejects out-of-range data and non-HTTPS image URLs', async () => {
    await assert.rejects(
      clientWith(async () => jsonResponse(rawCharizard({ name: '<script>' }))).getPokemon('charizard'),
      { status: 502 }
    );
    await assert.rejects(
      clientWith(async () =>
        jsonResponse(rawCharizard({ sprites: { front_default: 'javascript:alert(1)', other: null } }))
      ).getPokemon('charizard'),
      { status: 502 }
    );
  });

  it('rejects oversized responses', async () => {
    const client = clientWith(async () =>
      new Response('{}', { status: 200, headers: { 'content-length': String(10 * 1024 * 1024) } })
    );
    await assert.rejects(client.getPokemon('pikachu'), { status: 502 });
  });
});
