const { Router } = require('express');
const db = require('../db');
const { fetchPokemon, PokeApiError } = require('../services/pokeapi');

const router = Router();

const STAT_KEYS = ['hp', 'attack', 'defense', 'specialAttack', 'specialDefense', 'speed'];

function toDto(row) {
  return {
    id: row.id,
    pokemonId: row.pokemon_id,
    name: row.name,
    nickname: row.nickname,
    level: row.level,
    notes: row.notes,
    spriteUrl: row.sprite_url,
    artworkUrl: row.artwork_url,
    types: JSON.parse(row.types),
    stats: JSON.parse(row.stats),
    height: row.height,
    weight: row.weight,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

function validateLevel(level) {
  const parsed = Number(level);
  if (!Number.isInteger(parsed) || parsed < 1 || parsed > 100) {
    return null;
  }
  return parsed;
}

// GET /api/my-pokemons/compare?ids=1,2
// Declared before "/:id" so the literal path is not swallowed by the param route.
router.get('/compare', (req, res) => {
  const ids = String(req.query.ids || '')
    .split(',')
    .map((v) => Number(v.trim()))
    .filter((v) => Number.isInteger(v) && v > 0);

  if (ids.length < 2) {
    return res.status(400).json({ error: 'Informe ao menos 2 ids em ?ids=1,2' });
  }

  const placeholders = ids.map(() => '?').join(',');
  const rows = db
    .prepare(`SELECT * FROM my_pokemons WHERE id IN (${placeholders})`)
    .all(...ids);

  if (rows.length < 2) {
    return res
      .status(404)
      .json({ error: 'Nao foi possivel encontrar pelo menos 2 Pokemons salvos com esses ids.' });
  }

  const pokemons = rows.map(toDto);

  // For each stat, report the value per Pokemon plus who holds the highest one.
  const comparison = STAT_KEYS.map((key) => {
    const values = pokemons.map((p) => ({
      id: p.id,
      nickname: p.nickname,
      value: p.stats?.[key] ?? 0,
    }));
    const max = Math.max(...values.map((v) => v.value));
    return {
      stat: key,
      max,
      values: values.map((v) => ({ ...v, isHighest: v.value === max && max > 0 })),
    };
  });

  const levels = pokemons.map((p) => p.level);
  res.json({
    pokemons,
    comparison,
    levelComparison: {
      max: Math.max(...levels),
      values: pokemons.map((p) => ({
        id: p.id,
        nickname: p.nickname,
        value: p.level,
        isHighest: p.level === Math.max(...levels),
      })),
    },
  });
});

// GET /api/my-pokemons
router.get('/', (req, res) => {
  const rows = db.prepare('SELECT * FROM my_pokemons ORDER BY created_at DESC, id DESC').all();
  res.json(rows.map(toDto));
});

// GET /api/my-pokemons/:id
router.get('/:id', (req, res) => {
  const row = db.prepare('SELECT * FROM my_pokemons WHERE id = ?').get(req.params.id);
  if (!row) return res.status(404).json({ error: 'Pokemon nao encontrado na colecao.' });
  res.json(toDto(row));
});

// POST /api/my-pokemons
router.post('/', async (req, res, next) => {
  try {
    const { pokemonId, nameOrId, nickname, level, notes } = req.body || {};

    const lookup = pokemonId ?? nameOrId;
    if (!lookup) {
      return res.status(400).json({ error: 'Informe "pokemonId" ou "nameOrId".' });
    }
    if (!nickname || !String(nickname).trim()) {
      return res.status(400).json({ error: 'O apelido e obrigatorio.' });
    }
    const parsedLevel = validateLevel(level);
    if (parsedLevel === null) {
      return res.status(400).json({ error: 'O nivel deve ser um inteiro entre 1 e 100.' });
    }

    // Enrich the saved record with fresh PokeAPI data so the list screen can
    // render sprites/types/stats without hitting the external API again.
    const pokemon = await fetchPokemon(lookup);

    const info = db
      .prepare(
        `INSERT INTO my_pokemons
           (pokemon_id, name, nickname, level, notes, sprite_url, artwork_url, types, stats, height, weight)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
      )
      .run(
        pokemon.pokemonId,
        pokemon.name,
        String(nickname).trim(),
        parsedLevel,
        String(notes || '').trim(),
        pokemon.spriteUrl,
        pokemon.artworkUrl,
        JSON.stringify(pokemon.types),
        JSON.stringify(pokemon.stats),
        pokemon.height,
        pokemon.weight
      );

    const row = db.prepare('SELECT * FROM my_pokemons WHERE id = ?').get(info.lastInsertRowid);
    res.status(201).json(toDto(row));
  } catch (err) {
    if (err instanceof PokeApiError) {
      return res.status(err.status).json({ error: err.message });
    }
    next(err);
  }
});

// PUT /api/my-pokemons/:id
router.put('/:id', (req, res) => {
  const existing = db.prepare('SELECT * FROM my_pokemons WHERE id = ?').get(req.params.id);
  if (!existing) return res.status(404).json({ error: 'Pokemon nao encontrado na colecao.' });

  const { nickname, level, notes } = req.body || {};

  const nextNickname = nickname === undefined ? existing.nickname : String(nickname).trim();
  if (!nextNickname) {
    return res.status(400).json({ error: 'O apelido e obrigatorio.' });
  }

  let nextLevel = existing.level;
  if (level !== undefined) {
    const parsed = validateLevel(level);
    if (parsed === null) {
      return res.status(400).json({ error: 'O nivel deve ser um inteiro entre 1 e 100.' });
    }
    nextLevel = parsed;
  }

  const nextNotes = notes === undefined ? existing.notes : String(notes).trim();

  db.prepare(
    `UPDATE my_pokemons
        SET nickname = ?, level = ?, notes = ?, updated_at = datetime('now')
      WHERE id = ?`
  ).run(nextNickname, nextLevel, nextNotes, existing.id);

  const row = db.prepare('SELECT * FROM my_pokemons WHERE id = ?').get(existing.id);
  res.json(toDto(row));
});

// DELETE /api/my-pokemons/:id
router.delete('/:id', (req, res) => {
  const info = db.prepare('DELETE FROM my_pokemons WHERE id = ?').run(req.params.id);
  if (info.changes === 0) {
    return res.status(404).json({ error: 'Pokemon nao encontrado na colecao.' });
  }
  res.json({ message: 'Pokemon removido da colecao.', id: Number(req.params.id) });
});

module.exports = router;
