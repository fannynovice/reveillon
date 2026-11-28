# Réveillon du 31 décembre : note de reprise pour Claude

Ce fichier résume le projet et la session de travail du 28/11/2026, pour reprendre sur un autre ordinateur.
Claude Code le lit automatiquement quand on ouvre ce dossier.

## Le projet

Site d'invitation au réveillon chez l'organisatrice. Les invités ouvrent un **lien personnel** depuis WhatsApp
(mobile d'abord), **sans compte**. Les données sont partagées entre tous et conservées.

- Hébergement : GitHub Pages (ce dépôt, racine, branche `main`).
- Données : Supabase, uniquement via des fonctions RPC (voir `supabase/schema.sql`).
- `config.js` contient l'URL et la clé publique Supabase de l'organisatrice : **ne jamais l'écraser** lors d'un envoi.
  Vide = mode démo (données dans le navigateur, clé admin `demo`).

## Parcours

| Page | Rôle |
|---|---|
| `etape0.html?i=<jeton>` | **Récap** (le lien envoyé). En haut : décompte du nouvel an. Puis « Je viens / Je ne viens pas ». Si « je viens » : action prioritaire (voter tant que le vote est ouvert, puis « Ce que j'apporte » en priorité après la date limite). Décompte de fin de vote, nombre d'invités qui viennent / non / sans réponse, récap des votes, « Qui apporte quoi » (seulement ceux qui viennent). |
| `etape1.html?i=…` | **Vote du thème** : thèmes avec photo et description, un vote par invité, modifiable jusqu'à la date limite. Après un vote, retour automatique au Récap (`&vote=ok` affiche une confirmation). |
| `etape2.html?i=…` | **Ce que j'apporte** : plat (salé / sucré) et boisson, aucun champ obligatoire. |
| `admin.html` | Clé admin. Date limite du vote, thèmes + photo (réduite à 900 px, stockée en data URL), ajout progressif d'invités, liens à envoyer (WhatsApp / copier), « Saisir sa réponse » à la place d'un invité. |
| `index.html` | Accueil neutre sans lien (redirige vers `etape0` si `?i=` présent). |
| `etape3.html` | Ancienne page, redirige vers `etape0`. |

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
- Réponses en français, ton simple.

## Reste à faire / points ouverts

- `supabase/schema.sql` a changé (réponse « Je viens / Non », verrou des étapes) : **le relancer dans Supabase**.
  Il n'a jamais été exécuté sur un vrai Supabase par Claude : à vérifier.
- Les easter eggs de la première version (téléphérique, sonnette…) n'ont pas été repris dans les pages actuelles.
- Infos pratiques (adresse, heure d'arrivée, dress code + paillettes, parking / covoiturage, couchages) présentes
  dans `archives/premiere-version/` mais pas encore dans le parcours actuel.
