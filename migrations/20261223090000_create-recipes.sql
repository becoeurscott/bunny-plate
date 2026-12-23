-- Recipes the Bunny Plate app downloads. A row with the id of a built-in recipe corrects it; any other id adds a recipe.
-- The app hides a recipe it can't read, so these checks refuse typing mistakes here instead.

CREATE FUNCTION public.recipe_ingredients_ok(list jsonb) RETURNS boolean
LANGUAGE sql IMMUTABLE SET search_path = '' AS $$
  SELECT CASE WHEN jsonb_typeof(list) = 'array' THEN (
    SELECT count(*) > 0
      AND count(DISTINCT (e->>'name') || '|' || (e->>'unit')) = count(*)
      AND bool_and(COALESCE(
        CASE WHEN jsonb_typeof(e->'name') = 'string' AND jsonb_typeof(e->'unit') = 'string'
               AND jsonb_typeof(e->'qty') = 'number' AND jsonb_typeof(e->'unitPrice') = 'number'
             THEN e->>'name' <> '' AND e->>'aisle' IN ('protein', 'carbs', 'produce', 'dairy', 'pantry')
               AND (e->>'qty')::numeric > 0 AND (e->>'qty')::numeric < 100000
               AND (e->>'unitPrice')::numeric >= 0 AND (e->>'unitPrice')::numeric < 1000
             ELSE false END, false))
    FROM jsonb_array_elements(list) AS e
  ) ELSE false END
$$;

CREATE FUNCTION public.recipe_steps_ok(list jsonb) RETURNS boolean
LANGUAGE sql IMMUTABLE SET search_path = '' AS $$
  SELECT CASE WHEN jsonb_typeof(list) = 'array' THEN (
    SELECT count(*) > 0
      AND bool_and(COALESCE(jsonb_typeof(e->'text') = 'string' AND e->>'text' <> '', false)
        AND COALESCE(jsonb_typeof(e->'action'), 'null') IN ('string', 'null')
        AND CASE COALESCE(jsonb_typeof(e->'seconds'), 'null')
              WHEN 'null' THEN true
              WHEN 'number' THEN (e->>'seconds')::numeric BETWEEN 1 AND 86400 AND (e->>'seconds')::numeric % 1 = 0
              ELSE false END)
    FROM jsonb_array_elements(list) AS e
  ) ELSE false END
$$;

CREATE TABLE public.recipes (
  id text PRIMARY KEY CHECK (id ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  title text NOT NULL CHECK (title <> ''),
  blurb text NOT NULL,
  emoji text NOT NULL,
  meal text NOT NULL CHECK (meal IN ('breakfast', 'lunch', 'dinner', 'snack')),
  servings integer NOT NULL CHECK (servings BETWEEN 1 AND 50),
  prep integer NOT NULL CHECK (prep BETWEEN 0 AND 1000),
  cook integer NOT NULL CHECK (cook BETWEEN 0 AND 1000),
  difficulty text NOT NULL CHECK (difficulty IN ('beginner', 'intermediate', 'advanced')),
  -- Per serving
  kcal integer NOT NULL CHECK (kcal BETWEEN 1 AND 3000),
  protein integer NOT NULL CHECK (protein BETWEEN 0 AND 1000),
  carbs integer NOT NULL CHECK (carbs BETWEEN 0 AND 1000),
  fat integer NOT NULL CHECK (fat BETWEEN 0 AND 1000),
  fiber integer NOT NULL CHECK (fiber BETWEEN 0 AND 1000),
  ingredients jsonb NOT NULL CHECK (public.recipe_ingredients_ok(ingredients)),
  steps jsonb NOT NULL CHECK (public.recipe_steps_ok(steps)),
  storage text NOT NULL,
  reheat text NOT NULL,
  -- No default on purpose: whoever adds a recipe has to say what it contains, or {} for none.
  allergens text[] NOT NULL CHECK (allergens <@ ARRAY['gluten', 'dairy', 'eggs', 'fish', 'nuts', 'soy']),
  diets text[] NOT NULL CHECK (cardinality(diets) > 0 AND diets <@ ARRAY['omnivore', 'pescatarian', 'vegetarian', 'vegan']),
  needs text[] NOT NULL CHECK (needs <@ ARRAY['stove', 'oven', 'microwave', 'airFryer', 'blender']),
  -- New recipes stay private until this is switched on.
  published boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Everyone may read published recipes. Nobody can change anything from the app: only the dashboard can.
ALTER TABLE public.recipes ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.recipes FROM anon, authenticated;
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT ON public.recipes TO anon, authenticated;
CREATE POLICY "Published recipes are public" ON public.recipes FOR SELECT TO anon, authenticated USING (published);
