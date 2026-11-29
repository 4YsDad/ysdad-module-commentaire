# À faire — module Commentaire

## Décisions

- 29 novembre 2026 (t186u) : Patrick demande un module réutilisable pour toutes ses applis,
  qui permet aux usagers d'envoyer un message directement au programmeur. Les messages
  arrivent dans **4ysdad@gmail.com** (jamais 3ysdad, adresse personnelle).
- Modèle approuvé : le composant `CmpCommentaire` de Ciné-Surveillance (captures du 29 nov.) :
  types 💬 Autre, 🚨 Urgence, ✏️ Faute de frappe, 🐛 Bogue, ❌ Erreur, ✨ Amélioration ;
  commentaire de 3 caractères minimum ; images jointes (Photo, Fichier, Coller,
  glisser-déposer / Ctrl+V) ; position GPS ; boutons Annuler et Envoyer (vert).
- Icône flottante ronde, déplaçable, en avant-plan de toute l'appli (sinon de chaque page),
  position mémorisée. Icône : phylactère blanc avec une roue d'engrenage à l'intérieur (t188u, remplace les lignes de texte).
- Couleurs : bleu 💙 par défaut. Jamais d'orange, de kaki ni de beige.
- Premier usage : Jeu du 12.

- 29 nov. 2026 (t187u) : module créé à neuf d'après les captures (pas de code de Ciné-Surveillance),
  avec un vrai envoi par courriel. Il devient le standard pour toutes les applis.
- Envoi : document Firestore `commentaires_programmeur` + fonction Firebase `envoyerCommentaireProgrammeur`
  (nodemailer, Gmail de 4ysdad avec mot de passe d'application en secret). Destinataire fixé côté serveur.

## Fait

- [x] Paquet `ysdad_commentaire` v1.0.0 (bulle, fenêtre, images, GPS, textes fr/en/es, tests)
- [x] Fonction Firebase de référence et extrait de règles (`backend/`)

## En attente de Patrick

- Créer le mot de passe d'application Gmail de 4ysdad@gmail.com (validation en deux étapes requise).
- Feu vert pour déployer la fonction et les règles dans chaque projet Firebase (Jeu du 12 en premier).

## Plus tard

- Glisser-déposer d'images sur Windows natif (aujourd'hui : version web seulement).
