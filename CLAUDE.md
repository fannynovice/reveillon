# Réveillon du 31 décembre : note de reprise pour Claude

Ce fichier résume le projet et la session de travail du 28/11/2026, pour reprendre sur un autre ordinateur.
Claude Code le lit automatiquement quand on ouvre ce dossier.

## Le projet

Site d'invitation au réveillon chez l'organisatrice. Les invités ouvrent **un lien unique, le même pour tous**
(`index.html`) depuis WhatsApp (mobile d'abord), et s'identifient avec leur **prénom, sans mot de passe**
(fonction `guest_login`). Le jeton de l'invité est alors mémorisé sur l'appareil (`localStorage`, clé
`reveillon-invite`). Les anciens liens personnels `etape0.html?i=<jeton>` marchent toujours (dépannage).
Les données sont partagées entre tous et conservées.

Connexion par prénom : nom complet identique, sinon premier mot du nom ; majuscules, accents et espaces ignorés
(`_norm` en SQL = `norm` en JS). Plusieurs invités possibles = refus « prenom_ambigu » ; l'admin signale ces cas.
Prénom inconnu : `index.html` demande confirmation (« Oui, c'est moi : m'ajouter » / « Corriger mon prénom »), puis
`guest_login(p_name, p_create := true)` ajoute l'invité (`self_registered = true`, étiquette « Ajouté·e par le lien »
dans l'admin) et le connecte. Nom tapé tout en minuscules → majuscules aux mots (`initcap` / équivalent JS).
Choix assumé : sans mot de passe, quiconque connaît un prénom peut répondre à la place de cet invité, et quiconque
a le lien peut s'ajouter à la liste (l'admin peut supprimer un intrus).

- Hébergement : GitHub Pages (ce dépôt, racine, branche `main`).
- Données : Supabase, uniquement via des fonctions RPC (voir `supabase/schema.sql`).
- `config.js` contient l'URL et la clé publique Supabase de l'organisatrice : **ne jamais l'écraser** lors d'un envoi.
  Vide = mode démo (données dans le navigateur, clé admin `demo`).

## Parcours

| Page | Rôle |
|---|---|
| `etape0.html?i=<jeton>` | **Récap** (le lien envoyé). En haut : décompte du nouvel an. Puis « Je viens / Je ne viens pas ». Si « je viens » : action prioritaire (voter tant que le vote est ouvert, puis « Ce que j'apporte » en priorité après la date limite). Décompte de fin de vote, **la table du réveillon** (voir plus bas), récap des votes, « Qui apporte quoi » (seulement ceux qui viennent). |
| `etape1.html?i=…` | **Vote du thème** : thèmes avec photo et description, un vote par invité, modifiable jusqu'à la date limite. Après un vote, retour automatique au Récap (`&vote=ok` affiche une confirmation). |
| `etape2.html?i=…` | **Ce que j'apporte** : plat (salé / sucré) et boisson, aucun champ obligatoire. |
| `admin.html` | Clé admin. Date limite du vote, thèmes + photo (réduite à 900 px, stockée en data URL), ajout progressif d'invités, liens à envoyer (WhatsApp / copier), « Saisir sa réponse » à la place d'un invité. |
| `index.html` | **Lien unique** : connexion par prénom, puis `etape0`. Déjà connecté sur l'appareil → `etape0` directement. `?i=` → `etape0`. `?perdu=1` : invité introuvable (supprimé). |
| `etape3.html` | Ancienne page, redirige vers `etape0`. |

**La table du réveillon** (Récap), version festive : nappe rouge velours à dentelle dorée, guirlande lumineuse
(28 ampoules qui scintillent), confettis, plateau crème au centre avec deux coupes au trait or, « 31 · 12 » et
**uniquement le nombre d'invités qui ont accepté** (choix de l'organisatrice : aucun total d'invités affiché aux
invités, ni chaises vides, ni « X votes sur N invités »). Prénoms et « invités ont accepté » en Great Vibes
(calligraphie, Google Fonts). Les invités « oui » s'assoient dans l'ordre d'arrivée (`attending_at`, réglé quand
l'invité passe à « oui ») ; les autres n'apparaissent pas. Avatar = photo de l'invité, sinon initiales sur une couleur
tirée du nom ; pastille or « +N » s'il vient accompagné. Taille des places calculée pour tenir sur le cercle
(24 à 56 px ; prénoms affichés à partir de 34 px). Les nouveaux arrivants apparaissent avec une petite animation.
L'invité est repéré par un halo or autour de sa place, avec son prénom (champ `moi` de `participants`). Sous la table, s'il vient :
« Ajouter / Changer ma photo », « Retirer ». La photo est recadrée en carré 240 px JPEG dans la page (≈ 5 à 25 Ko),
enregistrée par `guest_set_photo` (data URL, 150 000 caractères max).

**Accompagnants** : sous « Je viens », case « Avec un adulte » et compteur d'enfants (0 à 10), enregistrés aussitôt
(`guest_set_accomp`, colonnes `plus_adulte` / `enfants`, remis à zéro par « Je ne viens pas »). L'admin les voit
(badge « + 1 adulte · 2 enfants », total « N personnes attendues » dans le résumé) et peut les saisir
(`admin_set_accomp`, dans « Saisir sa réponse »).

Règles : les étapes 1 et 2 ne sont accessibles qu'aux invités qui ont dit « Je viens » (verrou dans la page **et** dans
Supabase via `_require_attending`). Répondre « Je ne viens pas » efface le vote et l'apport de l'invité.

## Architecture du code (important)

- **Chaque page est autonome** : le style de base, le mode démo (`window.Mock`) et le code commun (`window.App`)
  sont **copiés dans chaque fichier HTML** (choix fait après une erreur « App is not defined » quand `app.js` manquait).
  Toute modification du code commun ou du mode démo doit être répétée dans les 5 pages
  (`index`, `admin`, `etape0`, `etape1`, `etape2`). Le mode démo doit imiter exactement les fonctions SQL.
- **Thème visuel « Grand Hôtel des Neiges »** (pages invités seulement, l'admin reste neutre) : bloc CSS
  « Thème « Grand Hôtel des Neiges » » ajouté à la fin du `<style>` de `index`, `etape0`, `etape1`, `etape2`.
  Palette nuit `#1B2A4A`, crème `#F3EAD7`, rouge téléphérique `#C8372D`, or `#C9A24B` / `#E6CF8E`.
  Polices Google : Limelight (titres), Josefin Sans (texte), Cormorant Garamond (italiques).
  Comptes à rebours façon tableau des départs, thèmes en étiquettes de bagage crème, montagnes en pied de page.
- `supabase/schema.sql` est **rejouable** : le relancer en entier dans le SQL Editor met à jour la base sans perte
  (tables `if not exists`, `alter table … add column if not exists`, fonctions `create or replace`, anciennes
  signatures supprimées). La dernière ligne affiche la clé admin.

## Archives

- `archives/maquettes/` : les 3 directions visuelles proposées au départ (Grand Hôtel des Neiges retenue).
- `archives/premiere-version/` : la première page complète « Grand Hôtel » (une seule page, textes d'accueil,
  conditions de séjour, easter eggs : téléphérique, sonnette du concierge, lune ×5, « paillettes »). Base de textes
  et d'idées pour la suite.

## Façon de travailler souhaitée

- Tester **en local** (mode démo, serveur local, format mobile) avant tout envoi.
- **Ne pousser sur GitHub que sur demande explicite**, en relisant d'abord l'état du dépôt (l'organisatrice modifie
  parfois des fichiers directement sur github.com). Ne jamais envoyer `config.js`.
- Réponses en français, ton simple. Côté invités, le site **tutoie** (pages invités et messages communs) ; l'admin aussi.

## Reste à faire / points ouverts

- `supabase/schema.sql` a changé (réponse « Je viens / Non », verrou des étapes, `guest_login` pour le lien
  unique, puis photos et ordre d'arrivée pour la table) : **le relancer dans Supabase** après chaque envoi, sinon la
  page en ligne appelle des fonctions absentes. Le script se termine par `notify pgrst, 'reload schema'`.
- Tester en local : `.claude/serve.ps1 -Demo` (serveur PowerShell, sert un `config.js` vide = mode démo sans
  toucher au vrai fichier). Le dossier `.claude/` est exclu de Git via `.git/info/exclude`.
  Il n'a jamais été exécuté sur un vrai Supabase par Claude : à vérifier.
- Les easter eggs de la première version (téléphérique, sonnette…) n'ont pas été repris dans les pages actuelles.
- Infos pratiques (adresse, heure d'arrivée, dress code + paillettes, parking / covoiturage, couchages) présentes
  dans `archives/premiere-version/` mais pas encore dans le parcours actuel.
