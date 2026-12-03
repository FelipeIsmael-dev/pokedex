const {
  z,
  pokemonIdSchema,
  nameOrIdSchema,
  slugSchema,
  httpsUrlSchema,
  statsSchema,
} = require('../../shared/validation');

const searchParamsSchema = z.strictObject({ nameOrId: nameOrIdSchema });

const measureSchema = z.int().min(0).nullable();

const pokemonSchema = z.strictObject({
  pokemonId: pokemonIdSchema,
  name: slugSchema,
  height: measureSchema,
  weight: measureSchema,
  baseExperience: measureSchema,
  types: z.array(slugSchema.max(30)).min(1).max(2),
  abilities: z.array(slugSchema).max(10),
  spriteUrl: httpsUrlSchema.nullable(),
  artworkUrl: httpsUrlSchema.nullable(),
  stats: statsSchema,
});

const namedResourceSchema = z.object({ name: z.string().max(100) });
const optionalUrlSchema = z.string().max(4096).nullish();

const pokeApiPokemonSchema = z.object({
  id: z.int().positive(),
  name: z.string().max(100),
  height: z.int().nullish(),
  weight: z.int().nullish(),
  base_experience: z.int().nullish(),
  types: z.array(z.object({ slot: z.int(), type: namedResourceSchema })).max(10),
  abilities: z.array(z.object({ ability: namedResourceSchema.nullable() })).max(20).default([]),
  stats: z.array(z.object({ base_stat: z.int(), stat: namedResourceSchema })).max(20),
  sprites: z
    .object({
      front_default: optionalUrlSchema,
      other: z
        .object({
          'official-artwork': z.object({ front_default: optionalUrlSchema }).nullish(),
        })
        .nullish(),
    })
    .nullish(),
});

module.exports = { searchParamsSchema, pokemonSchema, pokeApiPokemonSchema };
