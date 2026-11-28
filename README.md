# Réveillon : version fonctionnelle

Pages simples, sans habillage graphique, pour valider le fonctionnement avant d'appliquer un thème visuel.
Hébergement : GitHub Pages. Données : Supabase. Les invités n'ont pas de compte : chacun reçoit un lien personnel.

## Pages

| Page | Pour qui | Rôle |
|---|---|---|
| `etape1.html?i=…` | Invité | Étape 1 : vote du thème (photo + description), modifiable jusqu'à la date limite, puis résultat |
| `etape2.html?i=…` | Invité | Étape 2 : ce qu'il apporte à manger (salé / sucré) et à boire |
| `etape3.html?i=…` | Invité | Étape 3 : liste de tous les participants et de ce qu'ils apportent (identique pour tous) |
| `admin.html` | Toi | Date limite du vote, thèmes et photos, ajout d'invités, liens à envoyer, saisie de l'étape 2 pour un invité |
| `index.html` | Tout le monde | Accueil neutre pour qui arrive sans lien |

Chaque page est autonome (style et code inclus). Fichiers à part : `config.js` (connexion Supabase ; sans lui, mode démo) et `supabase/schema.sql`.

## Mode démo

Tant que `config.js` est vide, tout fonctionne dans le navigateur, sans Supabase (bandeau jaune).
Clé admin : `demo`. Pratique pour essayer : ouvre `admin.html`, ajoute un thème et un invité, puis clique sur son lien.

## Mise en ligne

1. **Supabase** : *SQL Editor → New query*, colle `supabase/schema.sql`, *Run*.
   Le résultat affiche **ta clé admin** (`ta_cle_admin`). Garde-la pour toi.
   Tu peux exécuter ce fichier dans le même projet Supabase que la première version : les tables sont différentes.
2. *Project Settings → API* : copie l'URL du projet et la clé **anon public** ou **publishable** dans `config.js`.
   Jamais la clé `service_role` / `secret`.
3. **GitHub** : dépose les fichiers à la racine du dépôt (*Add file → Upload files*), puis *Settings → Pages → main / root*.
4. Ouvre `https://<compte>.github.io/<depot>/admin.html`, entre ta clé admin.

## Utilisation côté admin

- **Date limite** : après cette date, les invités voient le résultat et ne peuvent plus voter.
- **Thèmes** : nom, description, photo (réduite automatiquement à 900 px), ordre d'affichage. Supprimer un thème annule ses votes.
- **Invités** : un nom par ligne, autant de fois que tu veux. Chaque invité a un lien personnel :
  « Envoyer sur WhatsApp » ouvre WhatsApp avec le message prêt, il ne reste qu'à choisir le contact.
- **Saisir l'apport** : remplit l'étape 2 à la place d'un invité (marqué « Apport saisi par toi »).
- Supprimer un invité désactive son lien.

## Sécurité

- Les tables sont fermées : la page passe par des fonctions qui vérifient le jeton de l'invité ou la clé admin.
- Un invité ne voit que son propre lien. L'étape 3 montre les noms et les apports, jamais les liens.
- La clé admin est mémorisée sur l'appareil où tu l'as saisie (« Se déconnecter » l'efface).
- Si une clé ou un lien fuite : nouvelle clé admin avec
  `update settings set admin_key = replace(gen_random_uuid()::text,'-','') where id = 1;`
  ou supprime l'invité et recrée-le (nouveau lien).
