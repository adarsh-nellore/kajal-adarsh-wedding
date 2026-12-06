-- Travel details, one row per guest, entered by guests on the /travel page.
--
--   arrival_*, departure_*   date, time and flight number (any of them may be left blank)
--   lodging                  'andaz' or 'other'; lodging_address is the Airbnb / other address, only with 'other'
--   submitted_by             who filled it in (a party member's name)
--
-- wedding_travel is private, like wedding_guests: RLS on, no grants to anon or authenticated.
-- The site reads and writes it two ways, both security definer, both keyed the way the RSVP's
-- party lookup is: by the party number plus the name of someone in that party (picked from
-- wedding_guest_list), so a guest only ever sees or changes their own party:
--   wedding_travel_party(party, name)           the party's people and what's saved for each
--   wedding_travel_save(party, name, people)    saves them; returns the same as the read
--
-- Who is in a party's list: the named guests, left out if their latest RSVP says they aren't
-- coming (no RSVP yet counts as coming); plus ones only once their RSVP names them and says yes.
-- Plus ones are matched to the party's plus-one seats in order (a party with one is the usual case).
--
-- The admin site (service role) can read the table directly.

create table if not exists public.wedding_travel (
  guest_id          uuid primary key references public.wedding_guests(id) on delete cascade,
  arrival_date      date,
  arrival_time      time,
  arrival_flight    text check (char_length(arrival_flight) <= 20),
  departure_date    date,
  departure_time    time,
  departure_flight  text check (char_length(departure_flight) <= 20),
  lodging           text check (lodging in ('andaz', 'other')),
  lodging_address   text check (char_length(lodging_address) <= 500),
  submitted_by      text check (char_length(submitted_by) <= 300),
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  constraint wedding_travel_address_only_other check (lodging = 'other' or lodging_address is null)
);

alter table public.wedding_travel enable row level security;
revoke all on public.wedding_travel from anon, authenticated;

create or replace function public.wedding_travel_touch()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  new.arrival_flight := upper(nullif(btrim(new.arrival_flight), ''));
  new.departure_flight := upper(nullif(btrim(new.departure_flight), ''));
  new.lodging_address := nullif(btrim(new.lodging_address), '');
  new.submitted_by := nullif(btrim(new.submitted_by), '');
  return new;
end;
$$;
revoke all on function public.wedding_travel_touch() from public, anon, authenticated;

drop trigger if exists wedding_travel_touch on public.wedding_travel;
create trigger wedding_travel_touch
  before insert or update on public.wedding_travel
  for each row execute function public.wedding_travel_touch();

-- The people of one party who get a travel card, in order. Internal: not callable from the site.
create or replace function public.wedding_travel_roster(p_party text)
returns table (ord bigint, id uuid, name text, plus boolean)
language sql
stable
security definer
set search_path = ''
as $$
  with named as (
    select g.id, g.display_name as name, g.sort_order, g.created_at
    from public.wedding_guests g
    where g.party::text = p_party and not g.is_plus_one and g.display_name <> ''
      and coalesce((
        select r.attending from public.wedding_rsvps r
        where r.party = p_party and not r.plus_one and lower(r.name) = lower(g.display_name)
        order by r.created_at desc limit 1
      ), true)
  ),
  seats as (
    select g.id, row_number() over (order by g.sort_order, g.created_at, g.id) as n
    from public.wedding_guests g
    where g.party::text = p_party and g.is_plus_one
  ),
  last_submission as (
    select r.submission_id from public.wedding_rsvps r
    where r.party = p_party and r.plus_one
    order by r.created_at desc limit 1
  ),
  replies as (
    select r.name, row_number() over (order by r.created_at, r.id) as n
    from public.wedding_rsvps r
    where r.party = p_party and r.plus_one and r.attending and btrim(r.name) <> ''
      and r.submission_id = (select submission_id from last_submission)
  )
  select row_number() over (order by o.grp, o.sort_order, o.created_at, o.id), o.id, o.name, o.plus
  from (
    select n.id, n.name, false as plus, 0 as grp, n.sort_order, n.created_at from named n
    union all
    select s.id, rp.name, true, 1, s.n::integer, now() from seats s join replies rp on rp.n = s.n
  ) o;
$$;
revoke all on function public.wedding_travel_roster(text) from public, anon, authenticated;

-- true when p_name is a named guest of that party (the person who looked themselves up)
create or replace function public.wedding_travel_is_member(p_party text, p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select char_length(coalesce(p_name, '')) <= 300 and exists (
    select 1 from public.wedding_guests g
    where g.party::text = p_party and not g.is_plus_one and g.display_name <> ''
      and lower(g.display_name) = lower(btrim(coalesce(p_name, '')))
  );
$$;
revoke all on function public.wedding_travel_is_member(text, text) from public, anon, authenticated;

-- [{"id": "…", "name": "Gita Patel", "plus": false, "travel": {"arrival_date": "2027-02-18", ...} | null}, ...]
create or replace function public.wedding_travel_view(p_party text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(
    jsonb_build_object(
      'id', r.id,
      'name', r.name,
      'plus', r.plus,
      'travel', case when t.guest_id is null then null else jsonb_build_object(
        'arrival_date', t.arrival_date,
        'arrival_time', to_char(t.arrival_time, 'HH24:MI'),
        'arrival_flight', t.arrival_flight,
        'departure_date', t.departure_date,
        'departure_time', to_char(t.departure_time, 'HH24:MI'),
        'departure_flight', t.departure_flight,
        'lodging', t.lodging,
        'lodging_address', t.lodging_address,
        'updated_at', t.updated_at
      ) end
    ) order by r.ord
  ), '[]'::jsonb)
  from public.wedding_travel_roster(p_party) r
  left join public.wedding_travel t on t.guest_id = r.id;
$$;
revoke all on function public.wedding_travel_view(text) from public, anon, authenticated;

-- null when the name isn't in that party; otherwise the party's people (see above)
create or replace function public.wedding_travel_party(p_party text, p_name text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case when public.wedding_travel_is_member(p_party, p_name) then public.wedding_travel_view(p_party) end;
$$;
revoke all on function public.wedding_travel_party(text, text) from public;
grant execute on function public.wedding_travel_party(text, text) to anon, authenticated;

-- p_people: [{"id": "…", "arrival_date": "2027-02-18", "arrival_time": "14:30", "arrival_flight": "AA 123",
--             "departure_date": …, "departure_time": …, "departure_flight": …, "lodging": "andaz"|"other",
--             "lodging_address": "…"}, ...]
-- Only people on this party's list can be saved. A person sent with every field blank has their row removed.
create or replace function public.wedding_travel_save(p_party text, p_name text, p_people jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  e jsonb;
  v public.wedding_travel;
  who text := btrim(p_name);
begin
  if not public.wedding_travel_is_member(p_party, p_name) then
    raise exception 'unknown guest' using errcode = '42501';
  end if;
  if jsonb_typeof(p_people) is distinct from 'array' or jsonb_array_length(p_people) > 20 then
    raise exception 'people must be a list of at most 20' using errcode = '22023';
  end if;

  for e in select * from jsonb_array_elements(p_people) loop
    if jsonb_typeof(e) is distinct from 'object' then
      raise exception 'each person must be an object' using errcode = '22023';
    end if;
    if not exists (select 1 from public.wedding_travel_roster(p_party) r where r.id = (e->>'id')::uuid) then
      raise exception 'not in this party' using errcode = '42501';
    end if;
    v.guest_id := (e->>'id')::uuid;
    v.arrival_date := nullif(e->>'arrival_date', '')::date;
    v.arrival_time := nullif(e->>'arrival_time', '')::time;
    v.arrival_flight := nullif(e->>'arrival_flight', '');
    v.departure_date := nullif(e->>'departure_date', '')::date;
    v.departure_time := nullif(e->>'departure_time', '')::time;
    v.departure_flight := nullif(e->>'departure_flight', '');
    v.lodging := nullif(e->>'lodging', '');
    v.lodging_address := case when v.lodging = 'other' then nullif(btrim(e->>'lodging_address'), '') end;

    if v.arrival_date is null and v.arrival_time is null and v.arrival_flight is null
       and v.departure_date is null and v.departure_time is null and v.departure_flight is null
       and v.lodging is null then
      delete from public.wedding_travel t where t.guest_id = v.guest_id;
    else
      insert into public.wedding_travel as t (guest_id, arrival_date, arrival_time, arrival_flight,
        departure_date, departure_time, departure_flight, lodging, lodging_address, submitted_by)
      values (v.guest_id, v.arrival_date, v.arrival_time, v.arrival_flight,
        v.departure_date, v.departure_time, v.departure_flight, v.lodging, v.lodging_address, who)
      on conflict (guest_id) do update set
        arrival_date = excluded.arrival_date, arrival_time = excluded.arrival_time,
        arrival_flight = excluded.arrival_flight, departure_date = excluded.departure_date,
        departure_time = excluded.departure_time, departure_flight = excluded.departure_flight,
        lodging = excluded.lodging, lodging_address = excluded.lodging_address,
        submitted_by = excluded.submitted_by;
    end if;
  end loop;

  return public.wedding_travel_view(p_party);
end;
$$;
revoke all on function public.wedding_travel_save(text, text, jsonb) from public;
grant execute on function public.wedding_travel_save(text, text, jsonb) to anon, authenticated;
