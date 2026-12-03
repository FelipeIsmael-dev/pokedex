ALTER TABLE pokedex.captured_pokemons
  ADD COLUMN is_favorite boolean NOT NULL DEFAULT false;

CREATE OR REPLACE VIEW pokedex.captured_pokemon_details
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
  c.updated_at,
  c.is_favorite
FROM pokedex.captured_pokemons c
JOIN pokedex.pokemon_species s ON s.id = c.species_id
LEFT JOIN LATERAL (
  SELECT array_agg(pt.name ORDER BY st.slot) AS types
  FROM pokedex.pokemon_species_types st
  JOIN pokedex.pokemon_types pt ON pt.id = st.type_id
  WHERE st.species_id = s.id
) t ON true;
