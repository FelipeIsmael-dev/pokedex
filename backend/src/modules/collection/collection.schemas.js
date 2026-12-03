const {
  z,
  CONTROL_CHARS,
  CONTROL_CHARS_EXCEPT_WHITESPACE,
  STAT_KEYS,
  idSchema,
  idStringSchema,
  pokemonIdSchema,
  nameOrIdSchema,
  slugSchema,
  httpsUrlSchema,
  statValueSchema,
  statsSchema,
} = require('../../shared/validation');

const NICKNAME_MAX = 30;
const NOTES_MAX = 500;
const COMPARE_MIN = 2;
const COMPARE_MAX = 6;
const LIST_MAX = 200;

const nicknameSchema = z
  .string({ error: 'O apelido é obrigatório e deve ser um texto.' })
  .trim()
  .min(1, 'O apelido é obrigatório.')
  .max(NICKNAME_MAX, `O apelido deve ter no máximo ${NICKNAME_MAX} caracteres.`)
  .refine((value) => !CONTROL_CHARS.test(value), 'O apelido contém caracteres inválidos.');

const levelMessage = 'O nível deve ser um número inteiro entre 1 e 100.';
const levelSchema = z.int({ error: levelMessage }).min(1, levelMessage).max(100, levelMessage);

const notesSchema = z
  .string({ error: 'As anotações devem ser um texto.' })
  .trim()
  .max(NOTES_MAX, `As anotações devem ter no máximo ${NOTES_MAX} caracteres.`)
  .refine(
    (value) => !CONTROL_CHARS_EXCEPT_WHITESPACE.test(value),
    'As anotações contêm caracteres inválidos.'
  );

const isFavoriteSchema = z.boolean({ error: 'O campo isFavorite deve ser true ou false.' });

const captureBodySchema = z
  .strictObject({
    pokemonId: pokemonIdSchema.optional(),
    nameOrId: nameOrIdSchema.optional(),
    nickname: nicknameSchema,
    level: levelSchema,
    notes: notesSchema.default(''),
    isFavorite: isFavoriteSchema.default(false),
  })
  .refine((body) => (body.pokemonId === undefined) !== (body.nameOrId === undefined), {
    message: 'Informe apenas um entre "pokemonId" e "nameOrId".',
    path: ['nameOrId'],
  })
  .transform(({ pokemonId, nameOrId, ...custom }) => ({
    lookup: pokemonId !== undefined ? String(pokemonId) : nameOrId,
    ...custom,
  }));

const updateBodySchema = z.strictObject({
  nickname: nicknameSchema,
  level: levelSchema,
  notes: notesSchema.default(''),
  isFavorite: isFavoriteSchema.default(false),
});

const patchBodySchema = z
  .strictObject({
    nickname: nicknameSchema.optional(),
    level: levelSchema.optional(),
    notes: notesSchema.optional(),
    isFavorite: isFavoriteSchema.optional(),
  })
  .refine((body) => Object.values(body).some((value) => value !== undefined), {
    message: 'Informe ao menos um campo para atualizar: nickname, level, notes ou isFavorite.',
  });

const listQuerySchema = z.strictObject({
  limit: z.coerce
    .number({ error: `O limit deve ser um inteiro entre 1 e ${LIST_MAX}.` })
    .int(`O limit deve ser um inteiro entre 1 e ${LIST_MAX}.`)
    .min(1, `O limit deve ser um inteiro entre 1 e ${LIST_MAX}.`)
    .max(LIST_MAX, `O limit deve ser um inteiro entre 1 e ${LIST_MAX}.`)
    .default(LIST_MAX),
  offset: z.coerce
    .number({ error: 'O offset deve ser um inteiro maior ou igual a 0.' })
    .int('O offset deve ser um inteiro maior ou igual a 0.')
    .min(0, 'O offset deve ser um inteiro maior ou igual a 0.')
    .max(1_000_000, 'O offset está fora do intervalo permitido.')
    .default(0),
});

const compareQuerySchema = z.strictObject({
  ids: z
    .string({ error: `Informe de ${COMPARE_MIN} a ${COMPARE_MAX} ids em ?ids=1,2.` })
    .max(100, 'A lista de ids é longa demais.')
    .transform((value) => value.split(',').map((id) => id.trim()))
    .pipe(
      z
        .array(idStringSchema)
        .min(COMPARE_MIN, `Informe de ${COMPARE_MIN} a ${COMPARE_MAX} ids em ?ids=1,2.`)
        .max(COMPARE_MAX, `Informe de ${COMPARE_MIN} a ${COMPARE_MAX} ids em ?ids=1,2.`)
    )
    .refine((ids) => new Set(ids).size === ids.length, 'Os ids da comparação não podem se repetir.'),
});

const timestampSchema = z.iso.datetime();

const capturedPokemonSchema = z.strictObject({
  id: idSchema,
  pokemonId: pokemonIdSchema,
  name: slugSchema,
  nickname: z.string().min(1).max(NICKNAME_MAX),
  level: levelSchema,
  notes: z.string().max(NOTES_MAX),
  isFavorite: z.boolean(),
  spriteUrl: httpsUrlSchema.nullable(),
  artworkUrl: httpsUrlSchema.nullable(),
  types: z.array(slugSchema.max(30)).max(2),
  stats: statsSchema,
  height: z.int().min(0).nullable(),
  weight: z.int().min(0).nullable(),
  createdAt: timestampSchema,
  updatedAt: timestampSchema,
});

const capturedPokemonListSchema = z.array(capturedPokemonSchema).max(LIST_MAX);

const comparisonValueSchema = z.strictObject({
  id: idSchema,
  nickname: z.string(),
  value: z.int().min(0),
  isHighest: z.boolean(),
});

const comparisonSchema = z.strictObject({
  pokemons: z.array(capturedPokemonSchema).min(COMPARE_MIN).max(COMPARE_MAX),
  comparison: z.array(
    z.strictObject({
      stat: z.enum(STAT_KEYS),
      max: statValueSchema,
      values: z.array(comparisonValueSchema),
    })
  ),
  levelComparison: z.strictObject({
    max: levelSchema,
    values: z.array(comparisonValueSchema),
  }),
});

module.exports = {
  captureBodySchema,
  updateBodySchema,
  patchBodySchema,
  listQuerySchema,
  compareQuerySchema,
  capturedPokemonSchema,
  capturedPokemonListSchema,
  comparisonSchema,
};
