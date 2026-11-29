## 1.1.0
- Retrait complet de la position GPS (t195u) : ce n'est pas nécessaire pour un
  commentaire. Plus de permission, plus de champ Firestore, plus de ligne dans
  le courriel, plus de textes fr/en/es, plus de dépendance `geolocator`.

## 1.0.0
- Première version (29 nov. 2026, t186u à t188u) : bulle flottante déplaçable en avant-plan de toute l'appli
  (phylactère avec roue d'engrenage, bleu par défaut), position mémorisée ; ou une bulle par page.
- Fenêtre « Commentaire » : 6 types, 3 caractères minimum, images (Photo, Fichier, Coller, glisser-déposer,
  Ctrl+V), position GPS, Annuler / Envoyer.
- Envoi par l'`envoyeur` de l'appli (Firestore) ; fonction Firebase fournie (`backend/`) qui envoie le
  courriel à 4ysdad@gmail.com. Secours : courriel ouvert dans l'appli de courriel de l'usager.
- Textes français (par défaut), anglais, espagnol.
