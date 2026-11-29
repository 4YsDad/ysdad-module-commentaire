# Module « Commentaire » — Ysdad 💙

Une **bulle flottante** (phylactère avec une roue d'engrenage) reste en avant-plan de toute l'appli.
L'usager peut la **déplacer du doigt** (la position est mémorisée) et la toucher pour ouvrir la fenêtre
**« Commentaire — Aidez-nous à améliorer cette application. »** :

- type de commentaire : 💬 Autre, 🚨 Urgence, ✏️ Faute de frappe, 🐛 Bogue, ❌ Erreur, ✨ Amélioration ;
- commentaire (3 caractères minimum, sinon un message d'aide s'affiche) ;
- images jointes facultatives (5 au plus) : **Photo**, **Fichier**, et en version web **Coller**,
  **glisser-déposer** ou **Ctrl+V** ; les images sont réduites automatiquement ;
- position GPS (latitude, longitude), si l'usager l'accepte ;
- **Annuler** (demande confirmation si quelque chose est écrit) et **Envoyer** (vert, désactivé tant que
  le type et le texte ne sont pas valides).

Chaque commentaire arrive par courriel dans **4ysdad@gmail.com** avec le nom de l'appli, la version,
la plateforme, le type, le texte, le GPS et les images. L'adresse personnelle n'est jamais utilisée.

![Bulle](capture-bulle.png) ![Fenêtre Commentaire](capture-fenetre.png)

Textes en français par défaut ; anglais et espagnol inclus. Bleu par défaut (aucun orange).
Fonctionne sur Android, iPhone et en version web (Flutter).

## 1. Dépendance Git

```yaml
dependencies:
  ysdad_commentaire:
    git:
      url: https://github.com/4YsDad/ysdad-module-commentaire.git
      ref: main
```

## 2. Brancher la bulle (avant-plan de toute l'appli)

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ysdad_commentaire/ysdad_commentaire.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  // … Firebase.initializeApp …
  YsdadCommentaire.configurer(
    nomAppli: 'Mon appli',
    navigatorKey: navigatorKey,
    // couleur: Color(0xFF1E6FD9),   // facultatif (bleu par défaut)
    // langue: null,                 // null = suivre la langue de l'appli (fr par défaut)
    envoyeur: (c) async {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      await FirebaseFirestore.instance.collection('commentaires_programmeur').add({
        ...c.versMap(octets: Blob.new), // images en octets (Blob Firestore)
        'uid': uid,
        'creeLe': FieldValue.serverTimestamp(),
      });
    },
  );
  runApp(const MonAppli());
}

MaterialApp(
  navigatorKey: navigatorKey,
  navigatorObservers: [YsdadCommentaire.observateur], // facultatif : nom de la page
  builder: (context, child) => YsdadCommentaireOverlay(child: child),
  home: const Accueil(),
);
```

- Cacher la bulle (ex. pendant l'écran d'ouverture) : `YsdadCommentaire.visible.value = false;`
- Ouvrir la fenêtre depuis un menu : `YsdadCommentaire.ouvrir(context);`
- Une bulle par page plutôt que globale : mettez `const YsdadBoutonCommentaire(page: 'Accueil')` dans le
  `Stack` de la page.
- Sans `envoyeur`, le commentaire s'ouvre dans l'appli de courriel de l'usager (adressé à 4ysdad, sans
  les images). C'est aussi la solution de secours proposée si l'envoi direct échoue.

## 3. Côté Firebase (une fois par projet) — envoi du courriel

Le courriel part d'une **fonction Firebase** : `backend/commentaire.ts`. Elle se déclenche à chaque
nouveau document dans `commentaires_programmeur`, envoie le courriel à **4ysdad@gmail.com** (adresse fixée
côté serveur) avec les images en pièces jointes, puis note `courriel.statut` (`envoye`, `echec` ou
`limite` : 10 commentaires par heure et par usager au plus).

1. Forfait Blaze (déjà requis pour les fonctions).
2. Dans le compte Google **4ysdad@gmail.com** : activer la validation en deux étapes, puis créer un
   **mot de passe d'application** (Compte Google → Sécurité → Mots de passe des applications).
3. Copier `backend/commentaire.ts` dans `functions/src/`, l'exporter dans `index.ts`
   (`export { envoyerCommentaireProgrammeur } from './commentaire';`), puis
   `npm install nodemailer && npm install -D @types/nodemailer`.
4. Ajouter les règles de `backend/firestore.rules.extrait` dans `firestore.rules`.
5. Secrets puis déploiement :
   ```
   firebase functions:secrets:set COMMENTAIRE_SMTP_USER    # 4ysdad@gmail.com
   firebase functions:secrets:set COMMENTAIRE_SMTP_PASS    # le mot de passe d'application
   firebase deploy --only functions:envoyerCommentaireProgrammeur,firestore:rules
   ```

Aucun secret n'est dans ce dépôt (public).

## Android : position GPS

Ajouter dans `android/app/src/main/AndroidManifest.xml` :
```xml
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```
Sans cette ligne, le commentaire part quand même, avec « Position non disponible ».
Pensez à déclarer la position (facultative) dans la politique de confidentialité et la section
« Sécurité des données » de Google Play. Pour ne pas demander la position : `avecPosition: false`.

## iPhone

Dans `ios/Runner/Info.plist` : `NSLocationWhenInUseUsageDescription`, `NSCameraUsageDescription`
et `NSPhotoLibraryUsageDescription`.
