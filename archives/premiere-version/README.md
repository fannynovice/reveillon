# Grand Hôtel des Neiges · Réveillon 2027

Page d'invitation + vote du thème + registre des réponses.
Page statique (GitHub Pages) et données dans Supabase. Les invités n'ont besoin d'aucun compte.

## Fichiers

| Fichier | Rôle |
|---|---|
| `index.html` | La page (design, textes, easter eggs) |
| `config.js` | **Le seul fichier à modifier** : clés Supabase, heure, adresse, date de clôture du vote |
| `supabase/schema.sql` | Tables + règles de sécurité, à exécuter une fois dans Supabase |

Sans clés dans `config.js`, la page tourne en **mode démo** (bandeau jaune) : les réponses restent sur l'appareil.

## Mise en ligne

1. **Supabase** : créer un projet, puis *SQL Editor → New query*, coller `supabase/schema.sql`, *Run*.
2. *Project Settings → API* : copier l'URL du projet et la clé **anon public** (ou **publishable**) dans `config.js`.
   Ne jamais y mettre la clé `service_role` / `secret`.
3. Remplir `arrivee`, `adresse` (ou laisser vide), `voteJusquau` dans `config.js`.
4. **GitHub** : pousser ce dossier dans un dépôt, puis *Settings → Pages → Deploy from a branch → main / root*.
5. Envoyer le lien `https://<compte>.github.io/<depot>/` sur WhatsApp.

## Côté hôte

- Toutes les réponses, avec les demandes de couchage et les mots privés : Supabase → *Table Editor* → vue `registre_hote`.
- Les invités ne voient que les noms, la présence, le nombre de personnes et les plats.
- Pour corriger ou supprimer une réponse : tables `rsvps` et `votes`.

## Easter eggs

- Toucher la cabine du téléphérique.
- La sonnette du concierge (en bas à droite) : elle sonne et le concierge donne des indices.
- Toucher la lune 5 fois de suite : tempête de neige.
- Signer le registre avec « paillettes » dans son nom : pluie de paillettes.
- Taper `neige` ou `paillettes` au clavier (ordinateur).
- Le numéro de chambre attribué à chaque invité.
- À minuit pile, le panneau des départs souhaite la bonne année avec des confettis dorés.
- Un message dans la console du navigateur pour les curieux.
