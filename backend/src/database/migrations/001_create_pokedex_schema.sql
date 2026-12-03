CREATE FUNCTION pokedex.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

CREATE TABLE pokedex.pokemon_species (
  id               integer       NOT NULL,
  name             varchar(50)   NOT NULL,
  height           integer,
  weight           integer,
  base_experience  integer,
  sprite_url       varchar(2048),
  artwork_url      varchar(2048),
  hp               smallint      NOT NULL,
  attack           smallint      NOT NULL,
  defense          smallint      NOT NULL,
  special_attack   smallint      NOT NULL,
  special_defense  smallint      NOT NULL,
  speed            smallint      NOT NULL,
  created_at       timestamptz   NOT NULL DEFAULT now(),
  updated_at       timestamptz   NOT NULL DEFAULT now(),
  CONSTRAINT pokemon_species_pkey PRIMARY KEY (id),
  CONSTRAINT pokemon_species_name_key UNIQUE (name),
  CONSTRAINT pokemon_species_id_chk CHECK (id BETWEEN 1 AND 100000),
  CONSTRAINT pokemon_species_name_chk CHECK (name ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  CONSTRAINT pokemon_species_height_chk CHECK (height >= 0),
  CONSTRAINT pokemon_species_weight_chk CHECK (weight >= 0),
  CONSTRAINT pokemon_species_base_experience_chk CHECK (base_experience >= 0),
  CONSTRAINT pokemon_species_sprite_url_chk CHECK (sprite_url ~ '^https://'),
  CONSTRAINT pokemon_species_artwork_url_chk CHECK (artwork_url ~ '^https://'),
  CONSTRAINT pokemon_species_stats_chk CHECK (
    hp BETWEEN 0 AND 255
    AND attack BETWEEN 0 AND 255
    AND defense BETWEEN 0 AND 255
    AND special_attack BETWEEN 0 AND 255
    AND special_defense BETWEEN 0 AND 255
    AND speed BETWEEN 0 AND 255
  )
);

CREATE TRIGGER pokemon_species_set_updated_at
BEFORE UPDATE ON pokedex.pokemon_species
FOR EACH ROW EXECUTE FUNCTION pokedex.set_updated_at();

CREATE TABLE pokedex.pokemon_types (
  id    integer      GENERATED ALWAYS AS IDENTITY,
  name  varchar(30)  NOT NULL,
  CONSTRAINT pokemon_types_pkey PRIMARY KEY (id),
  CONSTRAINT pokemon_types_name_key UNIQUE (name),
  CONSTRAINT pokemon_types_name_chk CHECK (name ~ '^[a-z0-9]+(-[a-z0-9]+)*$')
);

INSERT INTO pokedex.pokemon_types (name)
VALUES
  ('normal'), ('fire'), ('water'), ('electric'), ('grass'), ('ice'),
  ('fighting'), ('poison'), ('ground'), ('flying'), ('psychic'), ('bug'),
  ('rock'), ('ghost'), ('dragon'), ('dark'), ('steel'), ('fairy');

CREATE TABLE pokedex.pokemon_species_types (
  species_id  integer   NOT NULL,
  type_id     integer   NOT NULL,
  slot        smallint  NOT NULL,
  CONSTRAINT pokemon_species_types_pkey PRIMARY KEY (species_id, slot),
  CONSTRAINT pokemon_species_types_species_type_key UNIQUE (species_id, type_id),
  CONSTRAINT pokemon_species_types_slot_chk CHECK (slot BETWEEN 1 AND 2),
  CONSTRAINT pokemon_species_types_species_id_fkey FOREIGN KEY (species_id)
    REFERENCES pokedex.pokemon_species (id) ON DELETE CASCADE,
  CONSTRAINT pokemon_species_types_type_id_fkey FOREIGN KEY (type_id)
    REFERENCES pokedex.pokemon_types (id) ON DELETE RESTRICT
);

CREATE INDEX pokemon_species_types_type_id_idx ON pokedex.pokemon_species_types (type_id);

CREATE TABLE pokedex.captured_pokemons (
  id          integer       GENERATED ALWAYS AS IDENTITY,
  species_id  integer       NOT NULL,
  nickname    varchar(30)   NOT NULL,
  level       smallint      NOT NULL,
  notes       varchar(500)  NOT NULL DEFAULT '',
  created_at  timestamptz   NOT NULL DEFAULT now(),
  updated_at  timestamptz   NOT NULL DEFAULT now(),
  CONSTRAINT captured_pokemons_pkey PRIMARY KEY (id),
  CONSTRAINT captured_pokemons_species_id_fkey FOREIGN KEY (species_id)
    REFERENCES pokedex.pokemon_species (id) ON DELETE RESTRICT,
  CONSTRAINT captured_pokemons_nickname_chk CHECK (nickname <> '' AND nickname = btrim(nickname)),
  CONSTRAINT captured_pokemons_level_chk CHECK (level BETWEEN 1 AND 100),
  CONSTRAINT captured_pokemons_notes_chk CHECK (notes = btrim(notes))
);

CREATE INDEX captured_pokemons_species_id_idx ON pokedex.captured_pokemons (species_id);
CREATE INDEX captured_pokemons_created_at_id_idx ON pokedex.captured_pokemons (created_at DESC, id DESC);

CREATE TRIGGER captured_pokemons_set_updated_at
BEFORE UPDATE ON pokedex.captured_pokemons
FOR EACH ROW EXECUTE FUNCTION pokedex.set_updated_at();

CREATE VIEW pokedex.captured_pokemon_details
WITH (security_invoker = true)
AS
SELECT
  c.id,
  s.id AS pokemon_id,
  s.name,
  c.nickname,
  c.level,
  c.notes,
  s.sprite_url,
  s.artwork_url,
  s.height,
  s.weight,
  s.hp,
  s.attack,
  s.defense,
  s.special_attack,
  s.special_defense,
  s.speed,
  COALESCE(t.types, ARRAY[]::varchar[]) AS types,
  c.created_at,
  c.updated_at
FROM pokedex.captured_pokemons c
JOIN pokedex.pokemon_species s ON s.id = c.species_id
LEFT JOIN LATERAL (
  SELECT array_agg(pt.name ORDER BY st.slot) AS types
  FROM pokedex.pokemon_species_types st
  JOIN pokedex.pokemon_types pt ON pt.id = st.type_id
  WHERE st.species_id = s.id
) t ON true;
