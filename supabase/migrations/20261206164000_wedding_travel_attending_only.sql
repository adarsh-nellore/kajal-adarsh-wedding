-- Travel page: only people who are coming appear on it.
--
-- "Coming" is what the admin site (admin/index.html, matchReplies) calls a guest who isn't "Not coming":
--   named guest   their latest RSVP row for that party and name (a row from before parties existed, with no
--                 party, is the fallback), compared case-insensitively. attending = false means not coming.
--                 No RSVP at all ("No reply") counts as coming.
--   plus-one seat the party's plus-one seats take the rows of the party's latest plus-one submission, in order
--                 (seat 1 gets row 1, ...), whether or not that row says yes. A seat is on the travel page only
--                 if its row says yes and names the person (nobody to put on a card otherwise). A "Guest of X"
--                 row that says no (what the RSVP records when X declines) takes the seat off. A seat whose host
--                 declined is not removed because of that: like the admin, which counts it from its own row,
--                 it stays if its own row says yes.
-- Declined people are left out of the name search, out of their party's list, and can't be saved to. All of it
-- looks the same as "not found". Nothing about RSVPs (who said no, emails, phones) is readable by the site.
--
--   wedding_travel_guests()   new, public: the people the travel page's name search may show (party and name)
--   wedding_travel_people()   new, internal: every person who gets a travel card, all parties
--   wedding_travel_roster, wedding_travel_is_member: now read wedding_travel_people(); wedding_travel_party and
--   wedding_travel_save keep their signatures and use them, so the server refuses declined people too.
-- wedding_guest_list() is untouched (the RSVP page still lists everyone).

create or replace function public.wedding_travel_people()
returns table (party text, ord bigint, id uuid, name text, plus boolean)
language sql
stable
security definer
set search_path = ''
as $$
  with named as (
    select g.id, g.party::text as party, g.display_name as name, g.sort_order, g.created_at
    from public.wedding_guests g
    where not g.is_plus_one and g.display_name <> ''
      and coalesce((
        select r.attending from public.wedding_rsvps r
        where lower(btrim(r.name)) = lower(g.display_name)
          and ((r.party = g.party::text and not r.plus_one) or r.party is null)
        order by (r.party is not null) desc, r.created_at desc, r.id desc
        limit 1
      ), true)
  ),
  seats as (
    select g.id, g.party::text as party, g.sort_order, g.created_at,
           row_number() over (partition by g.party order by g.sort_order, g.created_at, g.id) as n
    from public.wedding_guests g
    where g.is_plus_one
  ),
  last_submission as (
    select distinct on (r.party) r.party, r.submission_id
    from public.wedding_rsvps r
    where r.party is not null and r.plus_one
    order by r.party, r.created_at desc, r.id desc
  ),
  replies as (
    select r.party, r.name, r.attending,
           row_number() over (partition by r.party order by r.created_at, r.id) as n
    from public.wedding_rsvps r
    join last_submission l on l.party = r.party and r.submission_id is not distinct from l.submission_id
    where r.plus_one
  ),
  coming_plus as (
    select s.id, s.party, rp.name, s.n::integer as sort_order, s.created_at
    from seats s
    join replies rp on rp.party = s.party and rp.n = s.n
    where rp.attending and btrim(rp.name) <> ''
  )
  select o.party,
         row_number() over (partition by o.party order by o.grp, o.sort_order, o.created_at, o.id),
         o.id, o.name, o.plus
  from (
    select n.id, n.party, n.name, false as plus, 0 as grp, n.sort_order, n.created_at from named n
    union all
    select c.id, c.party, c.name, true, 1, c.sort_order, c.created_at from coming_plus c
  ) o;
$$;
revoke all on function public.wedding_travel_people() from public, anon, authenticated;

-- One party's people who get a travel card, in order. Internal: not callable from the site.
create or replace function public.wedding_travel_roster(p_party text)
returns table (ord bigint, id uuid, name text, plus boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select p.ord, p.id, p.name, p.plus from public.wedding_travel_people() p where p.party = p_party;
$$;
revoke all on function public.wedding_travel_roster(text) from public, anon, authenticated;

-- true when p_name is a named guest of that party who is coming (the person who looked themselves up)
create or replace function public.wedding_travel_is_member(p_party text, p_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select char_length(coalesce(p_name, '')) <= 300 and exists (
    select 1 from public.wedding_travel_people() p
    where p.party = p_party and not p.plus
      and lower(p.name) = lower(btrim(coalesce(p_name, '')))
  );
$$;
revoke all on function public.wedding_travel_is_member(text, text) from public, anon, authenticated;

-- {"guests": [{"party": "2", "name": "Gita Patel"}, ...]}: the names the travel page's search may suggest,
-- in the guest list's order. Named guests who are coming (or haven't replied); no plus ones, no contact info,
-- no RSVP status.
create or replace function public.wedding_travel_guests()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('guests', coalesce(jsonb_agg(
    jsonb_build_object('party', p.party, 'name', p.name) order by p.party::integer, p.ord
  ), '[]'::jsonb))
  from public.wedding_travel_people() p
  where not p.plus;
$$;
revoke all on function public.wedding_travel_guests() from public;
grant execute on function public.wedding_travel_guests() to anon, authenticated;
