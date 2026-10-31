const fs = require('fs');
const path = require('path');
// Node's built-in SQLite driver (Node >= 22.5) - no native compilation needed.
const { DatabaseSync } = require('node:sqlite');

const dbPath = path.resolve(__dirname, '../..', process.env.DB_PATH || './data/pokedex.sqlite');
fs.mkdirSync(path.dirname(dbPath), { recursive: true });

const db = new DatabaseSync(dbPath);
db.exec('PRAGMA journal_mode = WAL');

db.exec(`
  CREATE TABLE IF NOT EXISTS my_pokemons (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    pokemon_id    INTEGER NOT NULL,
    name          TEXT    NOT NULL,
    nickname      TEXT    NOT NULL,
    level         INTEGER NOT NULL CHECK (level BETWEEN 1 AND 100),
    notes         TEXT    NOT NULL DEFAULT '',
    sprite_url    TEXT,
    artwork_url   TEXT,
    types         TEXT    NOT NULL DEFAULT '[]',
    stats         TEXT    NOT NULL DEFAULT '{}',
    height        INTEGER,
    weight        INTEGER,
    created_at    TEXT    NOT NULL DEFAULT (datetime('now')),
    updated_at    TEXT    NOT NULL DEFAULT (datetime('now'))
  );
`);

module.exports = db;
