-- =====================================================================
--  Grand Hôtel des Neiges — Réveillon 2027
--  À coller tel quel dans Supabase > SQL Editor > New query > Run.
--
--  Principe de sécurité :
--  - les invités n'ont pas de compte ; chaque téléphone reçoit un
--    identifiant aléatoire (device_id) gardé dans le navigateur ;
--  - les tables sont fermées au public (RLS sans politique) ;
--  - la page ne passe que par 4 fonctions : lire l'état public,
--    lire « mes » réponses, voter, signer le registre ;
--  - les demandes de couchage et les mots à l'hôte ne sont JAMAIS
--    renvoyés à la page : tu les lis dans Supabase > Table Editor.
-- =====================================================================

create table if not exists public.votes (
  device_id  uuid primary key,
  theme      text not null check (theme in ('apres-ski-86','annees-folles','chalet-jacquard','espions-cimes')),
  updated_at timestamptz not null default now()
);

create table if not exists public.rsvps (
  device_id  uuid primary key,
  name       text not null check (char_length(btrim(name)) between 1 and 60),
  status     text not null check (status in ('oui','peut-etre','non')),
  people     int  not null default 1 check (people between 1 and 8),
  dish_type  text check (dish_type in ('sale','sucre')),
  dish       text check (char_length(dish) <= 80),
  wants_bed  boolean not null default false,
  note       text check (char_length(note) <= 500),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.votes enable row level security;
alter table public.rsvps enable row level security;
revoke all on public.votes, public.rsvps from anon, authenticated;

-- ---------- Lecture publique : compteurs de votes + liste des invités
create or replace function public.get_state()
returns json language sql stable security definer set search_path = public as $$
  select json_build_object(
    'votes', (select coalesce(json_object_agg(theme, n), '{}'::json)
                from (select theme, count(*) as n from votes group by theme) t),
    'guests', (select coalesce(json_agg(json_build_object(
                  'name', name, 'status', status, 'people', people,
                  'dish_type', dish_type, 'dish', dish) order by created_at), '[]'::json)
                from rsvps where status <> 'non')
  );
$$;

-- ---------- Mes réponses (pour pré-remplir le formulaire sur mon téléphone)
create or replace function public.get_mine(p_device uuid)
returns json language sql stable security definer set search_path = public as $$
  select json_build_object(
    'theme', (select theme from votes where device_id = p_device),
    'rsvp',  (select row_to_json(r) from (
                select name, status, people, dish_type, dish, wants_bed, note
                from rsvps where device_id = p_device) r)
  );
$$;

-- ---------- Voter (un vote par téléphone, modifiable)
create or replace function public.cast_vote(p_device uuid, p_theme text)
returns void language sql security definer set search_path = public as $$
  insert into votes (device_id, theme) values (p_device, p_theme)
  on conflict (device_id) do update set theme = excluded.theme, updated_at = now();
$$;

-- ---------- Signer le registre (une réponse par téléphone, modifiable)
create or replace function public.save_rsvp(
  p_device uuid, p_name text, p_status text, p_people int,
  p_dish_type text, p_dish text, p_wants_bed boolean, p_note text)
returns void language sql security definer set search_path = public as $$
  insert into rsvps (device_id, name, status, people, dish_type, dish, wants_bed, note)
  values (p_device, btrim(p_name), p_status, p_people, p_dish_type,
          nullif(btrim(p_dish), ''), coalesce(p_wants_bed, false), nullif(btrim(p_note), ''))
  on conflict (device_id) do update set
    name = excluded.name, status = excluded.status, people = excluded.people,
    dish_type = excluded.dish_type, dish = excluded.dish,
    wants_bed = excluded.wants_bed, note = excluded.note, updated_at = now();
$$;

revoke all on function public.get_state(), public.get_mine(uuid), public.cast_vote(uuid, text),
  public.save_rsvp(uuid, text, text, int, text, text, boolean, text) from public;
grant execute on function public.get_state(), public.get_mine(uuid), public.cast_vote(uuid, text),
  public.save_rsvp(uuid, text, text, int, text, text, boolean, text) to anon, authenticated;

-- ---------- Vue pratique pour l'hôte (visible seulement dans le tableau de bord Supabase)
create or replace view public.registre_hote with (security_invoker = true) as
  select r.name as nom, r.status as presence, r.people as personnes,
         r.dish_type as plat, r.dish as detail_plat, r.wants_bed as couchage,
         r.note as mot, v.theme as vote, r.updated_at as maj
  from rsvps r left join votes v using (device_id)
  order by r.created_at;
revoke all on public.registre_hote from anon, authenticated;
