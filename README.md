# Réveillon du 31 décembre · Grand Hôtel des Neiges

Site d'invitation : chaque invité reçoit un lien personnel (sans compte), répond « Je viens / Je ne viens pas »,
vote pour le thème et indique ce qu'il apporte. Hébergement : GitHub Pages. Données : Supabase.
Pour reprendre le travail avec Claude, voir [`CLAUDE.md`](CLAUDE.md).

## Pages

| Page | Pour qui | Rôle |
|---|---|---|
| `etape0.html?i=…` | Invité | **Récap** (lien envoyé) : décompte du nouvel an, « Je viens / Je ne viens pas », action prioritaire, décompte de fin de vote, invités qui viennent / non / sans réponse, récap des votes, qui apporte quoi (seulement ceux qui viennent) |
| `etape1.html?i=…` | Invité qui vient | **Vote du thème** (photo + description), modifiable jusqu'à la date limite ; après un vote, retour au Récap |
| `etape2.html?i=…` | Invité qui vient | **Ce que j'apporte** : plat (salé / sucré) et boisson, rien d'obligatoire |
| `admin.html` | Organisatrice | Date limite du vote, thèmes et photos, ajout d'invités, liens à envoyer, saisie de la réponse d'un invité |
| `index.html` | Tout le monde | Accueil neutre pour qui arrive sans lien |
| `etape3.html` | — | Ancienne page, redirige vers le Récap |

Les étapes 1 et 2 sont verrouillées (grisées, et refusées par Supabase) tant que l'invité n'a pas répondu « Je viens ».
Répondre « Je ne viens pas » efface son vote et son apport.

Chaque page est autonome (style et code inclus). Fichiers à part : `config.js` (connexion Supabase ; sans lui, mode démo)
et `supabase/schema.sql`. Les pages invités portent le thème visuel « Grand Hôtel des Neiges » ; l'admin reste neutre.

## Mode démo

Tant que `config.js` est vide, tout fonctionne dans le navigateur, sans Supabase (bandeau jaune).
Clé admin : `demo`. Ouvre `admin.html`, ajoute un thème et un invité, puis clique sur son lien.

## Mise en ligne

1. **Supabase** : *SQL Editor → New query*, colle `supabase/schema.sql`, *Run*.
   Le résultat affiche **ta clé admin** (`ta_cle_admin`). Garde-la pour toi.
   **Mise à jour** : quand `schema.sql` change, relance-le en entier. Il ne supprime rien
   (invités, votes et réponses conservés, clé admin inchangée).
2. *Project Settings → API Keys* : copie l'URL du projet et la clé **anon public** ou **publishable** dans `config.js`.
   Jamais la clé `service_role` / `secret`.
3. **GitHub** : fichiers à la racine du dépôt, puis *Settings → Pages → main / root*.
4. Ouvre `https://<compte>.github.io/<depot>/admin.html` et entre ta clé admin.

## Utilisation côté admin

- **Date limite** : après cette date, les invités voient le résultat et ne peuvent plus voter.
- **Thèmes** : nom, description, photo (réduite automatiquement à 900 px), ordre d'affichage. Supprimer un thème annule ses votes.
- **Invités** : un nom par ligne, autant de fois que tu veux. Chaque invité a un lien personnel :
  « Envoyer sur WhatsApp » ouvre WhatsApp avec le message prêt, il ne reste qu'à choisir le contact.
- **Saisir sa réponse** : répond à la place d'un invité (vient ou non, ce qu'il apporte), marqué « saisi par toi ».
- Supprimer un invité désactive son lien.

## Sécurité

- Les tables sont fermées : la page passe par des fonctions qui vérifient le jeton de l'invité ou la clé admin.
- Un invité ne voit que son propre lien. Le Récap montre les noms, les réponses et les apports, jamais les liens.
- La clé admin est mémorisée sur l'appareil où tu l'as saisie (« Se déconnecter » l'efface).
- Si une clé ou un lien fuite : nouvelle clé admin avec
  `update settings set admin_key = replace(gen_random_uuid()::text,'-','') where id = 1;`
  ou supprime l'invité et recrée-le (nouveau lien).

## Archives

- `archives/maquettes/` : les 3 directions visuelles de départ.
- `archives/premiere-version/` : la première page complète « Grand Hôtel » (textes, infos pratiques, easter eggs).
