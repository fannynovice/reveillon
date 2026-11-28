-- =====================================================================
--  Réveillon : version fonctionnelle (invitations personnelles + admin)
--  À coller dans Supabase > SQL Editor > New query > Run.
--
--  Sécurité :
--  - chaque invité a un lien personnel contenant un jeton secret ;
--  - l'admin utilise une clé admin (générée ici, voir la fin du fichier) ;
--  - les tables sont fermées au public : la page passe uniquement par
--    les fonctions ci-dessous, qui vérifient le jeton ou la clé.
-- =====================================================================

create table if not exists public.settings (
  id            int primary key default 1 check (id = 1),
  vote_deadline timestamptz,
  admin_key     text not null default replace(gen_random_uuid()::text, '-', '')
);
insert into public.settings (id) values (1) on conflict (id) do nothing;

create table if not exists public.themes (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(btrim(name)) between 1 and 80),
  description text check (char_length(description) <= 600),
  photo       text check (photo is null or char_length(photo) <= 1500000), -- image compressée (data URL) ou lien https
  position    int not null default 0,
  created_at  timestamptz not null default now()
);

create table if not exists public.guests (
  id              uuid primary key default gen_random_uuid(),
  token           text not null unique default replace(gen_random_uuid()::text, '-', ''),
  name            text not null check (char_length(btrim(name)) between 1 and 80),
  theme_id        uuid references public.themes(id) on delete set null,
  voted_at        timestamptz,
  food            text check (char_length(food) <= 120),
  food_type       text check (food_type in ('sale','sucre')),
  drink           text check (char_length(drink) <= 120),
  contribution_at timestamptz,
  contribution_by text check (contribution_by in ('invite','admin')),
  created_at      timestamptz not null default now()
);

-- Réponse à l'invitation : 'oui' (je viens), 'non' (je ne viens pas), null (pas encore répondu).
-- Ajout compatible avec une base déjà créée : ce fichier peut être relancé sans perte de données.
alter table public.guests add column if not exists attending text check (attending in ('oui','non'));
update public.guests set attending = 'oui' where attending is null and contribution_at is not null;

-- La table du Récap : photo de l'invité (petite image compressée, data URL) et ordre d'arrivée à table
alter table public.guests add column if not exists photo text check (photo is null or char_length(photo) <= 150000);
alter table public.guests add column if not exists attending_at timestamptz;
-- Accompagnants : un adulte (oui / non) et un nombre d'enfants (0 à 10), seulement pour ceux qui viennent
alter table public.guests add column if not exists plus_adulte boolean not null default false;
alter table public.guests add column if not exists enfants int not null default 0 check (enfants between 0 and 10);
update public.guests set attending_at = coalesce(contribution_at, created_at) where attending = 'oui' and attending_at is null;

alter table public.settings enable row level security;
alter table public.themes   enable row level security;
alter table public.guests   enable row level security;
revoke all on public.settings, public.themes, public.guests from anon, authenticated;

-- ---------------------------------------------------------------------
--  Outils internes
-- ---------------------------------------------------------------------
create or replace function public._is_admin(p_key text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from settings where id = 1 and admin_key = p_key);
$$;

create or replace function public._require_admin(p_key text)
returns void language plpgsql stable security definer set search_path = public as $$
begin
  if not public._is_admin(p_key) then raise exception 'acces_refuse'; end if;
end $$;

create or replace function public._themes_json()
returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object(
           'id', t.id, 'name', t.name, 'description', t.description, 'photo', t.photo,
           'position', t.position,
           'votes', (select count(*) from guests g where g.theme_id = t.id))
         order by t.position, t.created_at), '[]'::json)
  from themes t;
$$;

-- p_token : l'invité qui regarde (« moi » = true sur sa ligne, pour le repérer à table)
drop function if exists public._participants_json();
create or replace function public._participants_json(p_token text default null)
returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object(
           'name', name, 'food', food, 'food_type', food_type, 'drink', drink,
           'attending', attending, 'answered', contribution_at is not null,
           'photo', photo, 'attending_at', attending_at, 'plus_adulte', plus_adulte, 'enfants', enfants, 'moi', p_token is not null and token = p_token)
         order by lower(name)), '[]'::json)
  from guests;
$$;

-- ---------------------------------------------------------------------
--  Côté invité (jeton personnel)
-- ---------------------------------------------------------------------
create or replace function public.guest_get(p_token text)
returns json language plpgsql stable security definer set search_path = public as $$
declare g guests;
begin
  select * into g from guests where token = p_token;
  if not found then raise exception 'lien_invalide'; end if;
  return json_build_object(
    'guest', json_build_object('name', g.name, 'theme_id', g.theme_id,
                               'food', g.food, 'food_type', g.food_type, 'drink', g.drink,
                               'attending', g.attending, 'answered', g.contribution_at is not null,
                               'plus_adulte', g.plus_adulte, 'enfants', g.enfants),
    'deadline', (select vote_deadline from settings where id = 1),
    'themes', public._themes_json());
end $$;

-- Nom simplifié pour la connexion par prénom : minuscules, sans accents, espaces réduits.
-- (Le mode démo fait la même chose en JavaScript.)
create or replace function public._norm(p text)
returns text language sql immutable set search_path = public as $$
  select translate(lower(btrim(regexp_replace(coalesce(p, ''), '\s+', ' ', 'g'))),
                   'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ', 'aaaaaaceeeeiiiinooooouuuuyy');
$$;

-- Invité qui s'est inscrit tout seul depuis le lien unique (prénom absent de la liste de l'admin)
alter table public.guests add column if not exists self_registered boolean not null default false;

-- Lien unique : l'invité tape son prénom (sans mot de passe) et récupère son jeton.
-- 1) nom complet identique, sinon 2) premier mot du nom (« Jo » trouve « Jo et Sam »).
-- Plusieurs invités possibles = 'prenom_ambigu' (taper le nom complet tel que l'organisatrice l'a saisi).
-- Prénom inconnu = 'prenom_inconnu' ; si p_create (l'invité a confirmé), il est ajouté à la liste et connecté.
drop function if exists public.guest_login(text);
create or replace function public.guest_login(p_name text, p_create boolean default false)
returns json language plpgsql security definer set search_path = public as $$
declare n text := public._norm(p_name); k int; g guests;
        propre text := btrim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'));
begin
  if n = '' then raise exception 'prenom_manquant'; end if;
  if char_length(propre) > 80 then raise exception 'prenom_trop_long'; end if;
  select count(*) into k from guests where public._norm(name) = n;
  if k = 0 then
    select count(*) into k from guests where split_part(public._norm(name), ' ', 1) = n;
    if k = 1 then select * into g from guests where split_part(public._norm(name), ' ', 1) = n; end if;
  elsif k = 1 then
    select * into g from guests where public._norm(name) = n;
  end if;
  if k > 1 then raise exception 'prenom_ambigu'; end if;
  if k = 0 then
    if not coalesce(p_create, false) then raise exception 'prenom_inconnu'; end if;
    -- Tapé tout en minuscules (« lucas martin ») : majuscules aux mots (« Lucas Martin »)
    insert into guests (name, self_registered) values (case when propre = lower(propre) then initcap(propre) else propre end, true) returning * into g;
    return json_build_object('token', g.token, 'name', g.name, 'created', true);
  end if;
  return json_build_object('token', g.token, 'name', g.name, 'created', false);
end $$;

-- Les étapes 1 (vote) et 2 (apport) sont réservées aux invités qui ont répondu « Je viens »
create or replace function public._require_attending(p_token text)
returns void language plpgsql stable security definer set search_path = public as $$
declare a text;
begin
  select attending into a from guests where token = p_token;
  if not found then raise exception 'lien_invalide'; end if;
  if a is distinct from 'oui' then raise exception 'pas_inscrit'; end if;
end $$;

-- Accueil : je viens / je ne viens pas.
-- « Non » efface le vote et l'apport (ils sont réservés à ceux qui viennent).
create or replace function public.guest_set_attending(p_token text, p_attending text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if p_attending is null or p_attending not in ('oui','non') then raise exception 'reponse_manquante'; end if;
  update guests set
    attending = p_attending,
    attending_at = case when p_attending = 'oui' then coalesce(case when attending = 'oui' then attending_at end, now()) end,
    theme_id  = case when p_attending = 'oui' then theme_id end,
    voted_at  = case when p_attending = 'oui' then voted_at end,
    food      = case when p_attending = 'oui' then food end,
    food_type = case when p_attending = 'oui' then food_type end,
    drink     = case when p_attending = 'oui' then drink end,
    contribution_at = case when p_attending = 'oui' then contribution_at end,
    contribution_by = case when p_attending = 'oui' then contribution_by end,
    plus_adulte = case when p_attending = 'oui' then plus_adulte else false end,
    enfants     = case when p_attending = 'oui' then enfants else 0 end
  where token = p_token;
  if not found then raise exception 'lien_invalide'; end if;
end $$;

create or replace function public.guest_vote(p_token text, p_theme uuid)
returns void language plpgsql security definer set search_path = public as $$
declare d timestamptz;
begin
  perform public._require_attending(p_token);
  select vote_deadline into d from settings where id = 1;
  if d is not null and now() > d then raise exception 'vote_clos'; end if;
  if not exists (select 1 from themes where id = p_theme) then raise exception 'theme_inconnu'; end if;
  update guests set theme_id = p_theme, voted_at = now() where token = p_token;
end $$;

-- Version précédente (avec la réponse oui/non dans l'étape 2)
drop function if exists public.guest_save_contribution(text, text, text, text, text);

-- Étape 2 : ce que j'apporte (seulement si « Je viens »)
create or replace function public.guest_save_contribution(p_token text, p_food text, p_food_type text, p_drink text)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_attending(p_token);
  update guests set
    food      = nullif(btrim(p_food), ''),
    food_type = case when nullif(btrim(p_food), '') is not null then p_food_type end,
    drink     = nullif(btrim(p_drink), ''),
    contribution_at = now(), contribution_by = 'invite'
  where token = p_token;
end $$;

-- Étape 3 : même liste pour tous (jeton invité valide, ou clé admin)
create or replace function public.participants(p_token text default null, p_key text default null)
returns json language plpgsql stable security definer set search_path = public as $$
begin
  if not (exists (select 1 from guests where token = p_token) or public._is_admin(p_key)) then
    raise exception 'lien_invalide';
  end if;
  return public._participants_json(p_token);
end $$;

-- Photo de l'invité pour la table (image réduite par la page). p_photo vide ou null = retirer.
create or replace function public.guest_set_photo(p_token text, p_photo text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if nullif(p_photo, '') is not null
     and (p_photo !~ '^data:image/(jpeg|png|webp);base64,' or char_length(p_photo) > 150000) then
    raise exception 'photo_invalide';
  end if;
  update guests set photo = nullif(p_photo, '') where token = p_token;
  if not found then raise exception 'lien_invalide'; end if;
end $$;

-- Accompagnants de l'invité (seulement s'il a répondu « Je viens ») : un adulte ou non, 0 à 10 enfants
create or replace function public.guest_set_accomp(p_token text, p_adulte boolean, p_enfants int)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_attending(p_token);
  if p_enfants is null or p_enfants < 0 or p_enfants > 10 then raise exception 'enfants_invalide'; end if;
  update guests set plus_adulte = coalesce(p_adulte, false), enfants = p_enfants where token = p_token;
end $$;

-- ---------------------------------------------------------------------
--  Côté admin (clé admin)
-- ---------------------------------------------------------------------
create or replace function public.admin_state(p_key text)
returns json language plpgsql stable security definer set search_path = public as $$
begin
  perform public._require_admin(p_key);
  return json_build_object(
    'deadline', (select vote_deadline from settings where id = 1),
    'themes', public._themes_json(),
    'guests', (select coalesce(json_agg(json_build_object(
                 'id', g.id, 'token', g.token, 'name', g.name,
                 'theme_id', g.theme_id, 'voted_at', g.voted_at,
                 'attending', g.attending,
                 'food', g.food, 'food_type', g.food_type, 'drink', g.drink,
                 'contribution_at', g.contribution_at, 'contribution_by', g.contribution_by,
                 'self_registered', g.self_registered, 'plus_adulte', g.plus_adulte, 'enfants', g.enfants)
               order by g.created_at), '[]'::json) from guests g));
end $$;

-- L'admin indique les accompagnants d'un invité qui vient (« Saisir sa réponse »)
create or replace function public.admin_set_accomp(p_key text, p_id uuid, p_adulte boolean, p_enfants int)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_admin(p_key);
  if p_enfants is null or p_enfants < 0 or p_enfants > 10 then raise exception 'enfants_invalide'; end if;
  update guests set plus_adulte = coalesce(p_adulte, false), enfants = p_enfants where id = p_id and attending = 'oui';
end $$;

create or replace function public.admin_set_deadline(p_key text, p_deadline timestamptz)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_admin(p_key);
  update settings set vote_deadline = p_deadline where id = 1;
end $$;

-- p_id null = nouveau thème ; p_photo null = garder la photo, '' = la retirer
create or replace function public.admin_save_theme(p_key text, p_id uuid, p_name text, p_description text, p_photo text, p_position int)
returns uuid language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  perform public._require_admin(p_key);
  if p_id is null then
    insert into themes (name, description, photo, position)
    values (btrim(p_name), nullif(btrim(p_description), ''), nullif(p_photo, ''), coalesce(p_position, 0))
    returning id into v_id;
  else
    update themes set
      name = btrim(p_name), description = nullif(btrim(p_description), ''),
      photo = case when p_photo is null then photo else nullif(p_photo, '') end,
      position = coalesce(p_position, position)
    where id = p_id returning id into v_id;
    if v_id is null then raise exception 'theme_inconnu'; end if;
  end if;
  return v_id;
end $$;

create or replace function public.admin_delete_theme(p_key text, p_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_admin(p_key);
  delete from themes where id = p_id;
end $$;

create or replace function public.admin_add_guests(p_key text, p_names text[])
returns int language plpgsql security definer set search_path = public as $$
declare n int;
begin
  perform public._require_admin(p_key);
  insert into guests (name)
  select btrim(x) from unnest(p_names) as x where char_length(btrim(x)) between 1 and 80;
  get diagnostics n = row_count;
  return n;
end $$;

create or replace function public.admin_rename_guest(p_key text, p_id uuid, p_name text)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_admin(p_key);
  update guests set name = btrim(p_name) where id = p_id;
end $$;

create or replace function public.admin_delete_guest(p_key text, p_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_admin(p_key);
  delete from guests where id = p_id;
end $$;

drop function if exists public.admin_set_contribution(text, uuid, text, text, text);

create or replace function public.admin_set_contribution(p_key text, p_id uuid, p_attending text, p_food text, p_food_type text, p_drink text)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform public._require_admin(p_key);
  if p_attending is null or p_attending not in ('oui','non') then raise exception 'reponse_manquante'; end if;
  update guests set
    attending = p_attending,
    attending_at = case when p_attending = 'oui' then coalesce(case when attending = 'oui' then attending_at end, now()) end,
    theme_id  = case when p_attending = 'oui' then theme_id end,
    voted_at  = case when p_attending = 'oui' then voted_at end,
    food      = case when p_attending = 'oui' then nullif(btrim(p_food), '') end,
    food_type = case when p_attending = 'oui' and nullif(btrim(p_food), '') is not null then p_food_type end,
    drink     = case when p_attending = 'oui' then nullif(btrim(p_drink), '') end,
    contribution_at = now(), contribution_by = 'admin',
    plus_adulte = case when p_attending = 'oui' then plus_adulte else false end,
    enfants     = case when p_attending = 'oui' then enfants else 0 end
  where id = p_id;
end $$;

-- ---------------------------------------------------------------------
--  Droits : seules les fonctions publiques sont appelables par la page
-- ---------------------------------------------------------------------
revoke all on function public._is_admin(text), public._require_admin(text), public._require_attending(text),
  public._themes_json(), public._participants_json(text), public._norm(text) from public, anon, authenticated;

revoke all on function
  public.guest_login(text, boolean),
  public.guest_get(text), public.guest_vote(text, uuid), public.guest_set_photo(text, text),
  public.guest_set_accomp(text, boolean, int), public.admin_set_accomp(text, uuid, boolean, int),
  public.guest_save_contribution(text, text, text, text), public.guest_set_attending(text, text),
  public.participants(text, text),
  public.admin_state(text), public.admin_set_deadline(text, timestamptz),
  public.admin_save_theme(text, uuid, text, text, text, int), public.admin_delete_theme(text, uuid),
  public.admin_add_guests(text, text[]), public.admin_rename_guest(text, uuid, text),
  public.admin_delete_guest(text, uuid),
  public.admin_set_contribution(text, uuid, text, text, text, text)
from public;

grant execute on function
  public.guest_login(text, boolean),
  public.guest_get(text), public.guest_vote(text, uuid), public.guest_set_photo(text, text),
  public.guest_set_accomp(text, boolean, int), public.admin_set_accomp(text, uuid, boolean, int),
  public.guest_save_contribution(text, text, text, text), public.guest_set_attending(text, text),
  public.participants(text, text),
  public.admin_state(text), public.admin_set_deadline(text, timestamptz),
  public.admin_save_theme(text, uuid, text, text, text, int), public.admin_delete_theme(text, uuid),
  public.admin_add_guests(text, text[]), public.admin_rename_guest(text, uuid, text),
  public.admin_delete_guest(text, uuid),
  public.admin_set_contribution(text, uuid, text, text, text, text)
to anon, authenticated;

-- ---------------------------------------------------------------------
--  Ta clé admin : elle s'affiche dans le résultat ci-dessous.
--  Garde-la pour toi (c'est elle qui ouvre admin.html).
--  Pour en générer une nouvelle :
--    update settings set admin_key = replace(gen_random_uuid()::text,'-','') where id = 1;
-- ---------------------------------------------------------------------
-- Supabase recharge la liste des fonctions (évite « Could not find the function … in the schema cache »)
notify pgrst, 'reload schema';

select admin_key as ta_cle_admin from public.settings where id = 1;
