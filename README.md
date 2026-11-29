# Réveillon du 31 décembre · Grand Hôtel des Neiges

Site d'invitation : tous les invités reçoivent le même lien, s'identifient avec leur prénom (sans mot de passe),
répondent « Je viens / Je ne viens pas », votent pour le thème et indiquent ce qu'ils apportent.
Hébergement : GitHub Pages. Données : Supabase.
Pour reprendre le travail avec Claude, voir [`CLAUDE.md`](CLAUDE.md).

## Pages

| Page | Pour qui | Rôle |
|---|---|---|
| `index.html` | Invités | **Le lien à envoyer**, une seule page : prénom → « Je viens / Je ne viens pas » → vote du thème → avec qui (partenaire, enfants) → ce que j'apporte → qui apporte quoi. Décompte du nouvel an et easter eggs. La page prend le style du thème voté. |
| `admin.html` | Organisatrice | Date limite du vote, thèmes, invités, liens, saisie de la réponse d'un invité |
| `etape0-3.html`, `v2/` | — | Anciennes adresses : redirigent vers `index.html` (les liens personnels `?i=` marchent toujours) |

La V1 (pages en plusieurs étapes, table du réveillon, photos) est rangée dans `archives/v1/`.
Les données Supabase sont les mêmes : rien à relancer.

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
- **Lien unique** : en haut de la section Invités, « Envoyer sur WhatsApp » prépare le message avec le lien commun.
- **Invités** : un nom par ligne, avec le prénom que l'invité tapera (le premier mot suffit, majuscules et accents
  ignorés). Deux invités avec le même prénom : ajoute l'initiale (« Marie D. ») et préviens-les ; l'admin affiche un ⚠.
  Un invité dont le prénom n'est pas dans la liste peut s'ajouter lui-même (après confirmation) : il apparaît avec
  l'étiquette « Ajouté·e par le lien ». Tu peux le renommer ou le supprimer.
  Chaque invité garde aussi un lien personnel, utile en dépannage.
- **Saisir sa réponse** : répond à la place d'un invité (vient ou non, ce qu'il apporte), marqué « saisi par toi ».
- Supprimer un invité désactive son lien.

## Sécurité

- Les tables sont fermées : la page passe par des fonctions qui vérifient le jeton de l'invité ou la clé admin.
- Connexion par prénom sans mot de passe : c'est simple, mais quelqu'un qui connaît le prénom d'un invité peut
  répondre à sa place, et quelqu'un qui a le lien peut s'ajouter à la liste. Acceptable pour une soirée entre proches ;
  ne pas y mettre d'information sensible, et ne pas diffuser le lien hors des invités.
- Un invité ne voit que son propre lien. Le Récap montre les noms, les réponses et les apports, jamais les liens.
- La clé admin est mémorisée sur l'appareil où tu l'as saisie (« Se déconnecter » l'efface).
- Si une clé ou un lien fuite : nouvelle clé admin avec
  `update settings set admin_key = replace(gen_random_uuid()::text,'-','') where id = 1;`
  ou supprime l'invité et recrée-le (nouveau lien).

## Archives

- `archives/maquettes/` : les 3 directions visuelles de départ.
- `archives/premiere-version/` : la première page complète « Grand Hôtel » (textes, infos pratiques, easter eggs).
