-- One gift price per email address. Only the gift-offer function may use this table: the app never reads it directly.
create table if not exists public.gift_offers (
  email text primary key check (email = lower(email) and length(email) <= 254),
  code_hash text,
  code_expires timestamptz,
  tries int not null default 0,
  sent_at timestamptz,
  sent_day date,
  sent_count int not null default 0,
  token_hash text,
  terms_at timestamptz,
  ends_at timestamptz,
  created_at timestamptz not null default now()
);
alter table public.gift_offers enable row level security;
revoke all on public.gift_offers from public, anon, authenticated;

-- 'ok' when a code may be sent now. A minute between codes, five a day for one address, 200 an hour for everyone.
create or replace function public.gift_send(p_email text, p_hash text) returns text
language plpgsql security definer set search_path = public as $$
declare r gift_offers;
begin
  perform pg_advisory_xact_lock(7031);
  select * into r from gift_offers where email = p_email;
  if r.ends_at is not null and r.ends_at <= now() then return 'used'; end if;
  if r.sent_at > now() - interval '1 minute' then return 'wait'; end if;
  if r.sent_day = current_date and r.sent_count >= 5 then return 'limit'; end if;
  if (select count(*) from gift_offers where sent_at > now() - interval '1 hour') >= 200 then return 'limit'; end if;
  insert into gift_offers (email, code_hash, code_expires, sent_at, sent_day, sent_count)
  values (p_email, p_hash, now() + interval '10 minutes', now(), current_date, 1)
  on conflict (email) do update set code_hash = p_hash, code_expires = now() + interval '10 minutes', tries = 0, sent_at = now(),
    sent_count = case when gift_offers.sent_day = current_date then gift_offers.sent_count + 1 else 1 end, sent_day = current_date;
  return 'ok';
end $$;

-- Five tries per code. A right code works once.
create or replace function public.gift_verify(p_email text, p_hash text, p_token_hash text) returns text
language plpgsql security definer set search_path = public as $$
declare r gift_offers;
begin
  select * into r from gift_offers where email = p_email for update;
  if r.email is null or r.code_hash is null or r.code_expires <= now() or r.tries >= 5 then return 'expired'; end if;
  if r.code_hash <> p_hash then
    update gift_offers set tries = tries + 1 where email = p_email;
    return 'wrong';
  end if;
  update gift_offers set code_hash = null, token_hash = p_token_hash where email = p_email;
  return 'ok';
end $$;

-- Accepting the terms starts the five minutes, once. Returns the seconds left, or -1 when the proof is wrong.
create or replace function public.gift_claim(p_email text, p_token_hash text) returns int
language plpgsql security definer set search_path = public as $$
declare r gift_offers;
begin
  select * into r from gift_offers where email = p_email for update;
  if r.token_hash is null or r.token_hash <> p_token_hash then return -1; end if;
  if r.ends_at is null then
    update gift_offers set terms_at = now(), ends_at = now() + interval '5 minutes' where email = p_email returning * into r;
  end if;
  return greatest(0, floor(extract(epoch from r.ends_at - now())))::int;
end $$;

-- The email couldn't be sent: the person may try again at once. It still counts toward the five a day.
create or replace function public.gift_unsend(p_email text, p_hash text) returns text
language sql security definer set search_path = public as $$
  update gift_offers set code_hash = null, sent_at = null where email = p_email and code_hash = p_hash returning 'ok';
$$;

revoke all on function public.gift_send(text, text), public.gift_unsend(text, text), public.gift_verify(text, text, text), public.gift_claim(text, text) from public, anon, authenticated;
grant execute on function public.gift_send(text, text), public.gift_unsend(text, text), public.gift_verify(text, text, text), public.gift_claim(text, text) to project_admin;
