-- What the "What people say" page in setup shows. Both tables are edited in the dashboard; the app can only read them.

-- One row. Set user_count to the real number of users. At 0 the app shows no number.
CREATE TABLE public.community (
  id integer PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  user_count integer NOT NULL DEFAULT 0 CHECK (user_count >= 0)
);
INSERT INTO public.community (id) VALUES (1);

-- Only words real people wrote, with their OK to use them.
CREATE TABLE public.reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (name <> '' AND char_length(name) <= 40),
  stars integer NOT NULL CHECK (stars BETWEEN 1 AND 5),
  text text NOT NULL CHECK (text <> '' AND char_length(text) <= 300),
  -- Where it was written, such as App Store.
  source text NOT NULL CHECK (source <> '' AND char_length(source) <= 40),
  -- A new review stays private until this is switched on.
  published boolean NOT NULL DEFAULT false,
  sort_order integer NOT NULL DEFAULT 1000
);

ALTER TABLE public.community ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.community, public.reviews FROM anon, authenticated;
GRANT SELECT ON public.community, public.reviews TO anon, authenticated;
CREATE POLICY "The user count is public" ON public.community FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Published reviews are public" ON public.reviews FOR SELECT TO anon, authenticated USING (published);
