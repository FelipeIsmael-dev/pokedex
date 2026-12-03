const { z } = require('zod');

z.config(z.locales.pt());

const MAX_INT4 = 2_147_483_647;
const MAX_POKEMON_ID = 100_000;
const MAX_URL_LENGTH = 2048;
const POKEMON_SLUG = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
const DIGITS = /^\d+$/;
const CONTROL_CHARS = /\p{Cc}/u;
const CONTROL_CHARS_EXCEPT_WHITESPACE = /[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F-\u009F]/;

function isHttpsUrl(value) {
  try {
    return new URL(value).protocol === 'https:';
  } catch {
    return false;
  }
}

const idSchema = z.int().min(1).max(MAX_INT4);

const idStringSchema = z
  .string()
  .regex(/^[1-9]\d{0,9}$/, 'O id deve ser um número inteiro positivo.')
  .transform(Number)
  .refine((id) => id <= MAX_INT4, 'O id está fora do intervalo permitido.');

const idParamsSchema = z.strictObject({ id: idStringSchema });

const pokemonIdSchema = z.int({ error: 'O pokemonId deve ser um número inteiro.' })
  .min(1, `O pokemonId deve estar entre 1 e ${MAX_POKEMON_ID}.`)
  .max(MAX_POKEMON_ID, `O pokemonId deve estar entre 1 e ${MAX_POKEMON_ID}.`);

const nameOrIdSchema = z
  .string({ error: 'Informe o nome ou o ID do Pokémon.' })
  .trim()
  .toLowerCase()
  .min(1, 'Informe o nome ou o ID do Pokémon.')
  .max(50, 'O nome ou ID do Pokémon deve ter no máximo 50 caracteres.')
  .regex(POKEMON_SLUG, 'Use apenas letras, números e hífens no nome ou ID do Pokémon.')
  .refine(
    (value) => !DIGITS.test(value) || (Number(value) >= 1 && Number(value) <= MAX_POKEMON_ID),
    `O ID do Pokémon deve estar entre 1 e ${MAX_POKEMON_ID}.`
  )
  .transform((value) => (DIGITS.test(value) ? String(Number(value)) : value));

const slugSchema = z.string().min(1).max(50).regex(POKEMON_SLUG);

const httpsUrlSchema = z
  .string()
  .max(MAX_URL_LENGTH)
  .refine(isHttpsUrl, 'A URL deve usar HTTPS.');

const statValueSchema = z.int().min(0).max(255);

const statsSchema = z.strictObject({
  hp: statValueSchema,
  attack: statValueSchema,
  defense: statValueSchema,
  specialAttack: statValueSchema,
  specialDefense: statValueSchema,
  speed: statValueSchema,
});

const STAT_KEYS = Object.freeze(Object.keys(statsSchema.shape));

module.exports = {
  z,
  MAX_INT4,
  MAX_POKEMON_ID,
  CONTROL_CHARS,
  CONTROL_CHARS_EXCEPT_WHITESPACE,
  STAT_KEYS,
  idSchema,
  idStringSchema,
  idParamsSchema,
  pokemonIdSchema,
  nameOrIdSchema,
  slugSchema,
  httpsUrlSchema,
  statValueSchema,
  statsSchema,
};
