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

## Parcours (V2, depuis le 29/11/2026)

La V1 en plusieurs pages a été remplacée par une **page unique allégée** : `index.html` (copie dans `archives/v1/`
de l'ancienne version : `index`, `etape0` à `etape3`, avec la table du réveillon et les photos).

- `index.html` : prénom (`guest_login`) → « Je viens / Je ne viens pas » (`guest_set_attending`) → si oui : vote du thème
  (`guest_vote`), « Je viens avec mon partenaire 🫰 » + enfants (`guest_set_accomp`), plat salé/sucré + boisson
  (`guest_save_contribution`), « Qui apporte quoi » (`participants`). Décompte du nouvel an, easter eggs de la première
  version (téléphérique, sonnette, lune ×5, « paillettes », confettis à minuit, console).
- **Habillage selon le thème voté** (`body[data-skin]`) : le thème est reconnu par un mot de son nom
  (« mauvais », « trompe », « occasion », « folles »). Au vote : vague de couleur, tampon géant, explosion, jingle.
  Sans vote : décor bleu nuit d'origine.
- `etape0.html` à `etape3.html` et `v2/index.html` : simples redirections vers `index.html` (en gardant `?i=`).
- `admin.html` : inchangé (ses liens `etape0.html?i=` passent par la redirection).
- La page invité est autonome (mode démo `window.Mock` limité aux fonctions invité, code commun inclus).
- L'organisatrice a autorisé l'envoi direct sur GitHub des retouches de la page invité ; demander pour le reste.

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
