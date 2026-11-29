import 'package:flutter/widgets.dart';

import 'modele.dart';

/// Textes de la bulle et de la fenêtre. Français par défaut ; anglais et
/// espagnol inclus. Choisis selon la langue de l'appli (Localizations).
class YsdadCommentaireTextes {
  const YsdadCommentaireTextes({
    required this.infoBulle,
    required this.titre,
    required this.sousTitre,
    required this.choisirType,
    required this.types,
    required this.champCommentaire,
    required this.indiceCommentaire,
    required this.aideMinimum,
    required this.imagesJointes,
    required this.facultatif,
    required this.photo,
    required this.fichier,
    required this.coller,
    required this.zoneDepot,
    required this.positionGps,
    required this.positionEnCours,
    required this.positionAbsente,
    required this.annuler,
    required this.envoyer,
    required this.aideEnvoyer,
    required this.merciTitre,
    required this.merciMessage,
    required this.erreurTitre,
    required this.erreurMessage,
    required this.envoyerParCourriel,
    required this.fermer,
    required this.quitterTitre,
    required this.quitterMessage,
    required this.quitterOui,
    required this.quitterNon,
    required this.tropImages,
    required this.imageTropGrosse,
    required this.imageIllisible,
    required this.collerVide,
  });

  final String infoBulle;
  final String titre;
  final String sousTitre;
  final String choisirType;
  final Map<TypeCommentaire, String> types;
  final String champCommentaire;
  final String indiceCommentaire;
  final String aideMinimum;
  final String imagesJointes;
  final String facultatif;
  final String photo;
  final String fichier;
  final String coller;
  final String zoneDepot;
  final String positionGps;
  final String positionEnCours;
  final String positionAbsente;
  final String annuler;
  final String envoyer;
  final String aideEnvoyer;
  final String merciTitre;
  final String merciMessage;
  final String erreurTitre;
  final String erreurMessage;
  final String envoyerParCourriel;
  final String fermer;
  final String quitterTitre;
  final String quitterMessage;
  final String quitterOui;
  final String quitterNon;
  final String tropImages;
  final String imageTropGrosse;
  final String imageIllisible;
  final String collerVide;

  static const fr = YsdadCommentaireTextes(
    infoBulle: 'Envoyer un commentaire au programmeur',
    titre: 'Commentaire',
    sousTitre: 'Aidez-nous à améliorer cette application.',
    choisirType: 'Sélectionnez un type de commentaire',
    types: {
      TypeCommentaire.autre: 'Autre',
      TypeCommentaire.urgence: 'Urgence',
      TypeCommentaire.fauteDeFrappe: 'Faute de frappe',
      TypeCommentaire.bogue: 'Bogue',
      TypeCommentaire.erreur: 'Erreur',
      TypeCommentaire.amelioration: 'Amélioration',
    },
    champCommentaire: 'Commentaire',
    indiceCommentaire: 'Décrivez votre commentaire…',
    aideMinimum: 'Au moins 3 caractères.',
    imagesJointes: 'Images jointes',
    facultatif: '(facultatif)',
    photo: 'Photo',
    fichier: 'Fichier',
    coller: 'Coller',
    zoneDepot: 'Glissez-déposez une image ici, ou Ctrl+V pour coller',
    positionGps: 'Position GPS',
    positionEnCours: 'Recherche de la position…',
    positionAbsente: 'Position non disponible',
    annuler: 'Annuler',
    envoyer: 'Envoyer',
    aideEnvoyer:
        'Sélectionnez un type et saisissez un commentaire (min. 3 car.)',
    merciTitre: 'Commentaire envoyé',
    merciMessage: 'Merci ! Le programmeur a bien reçu votre commentaire.',
    erreurTitre: 'Envoi impossible',
    erreurMessage:
        "Le commentaire n'a pas pu être envoyé. Vous pouvez réessayer ou l'envoyer par courriel.",
    envoyerParCourriel: 'Envoyer par courriel',
    fermer: 'Fermer',
    quitterTitre: 'Abandonner le commentaire ?',
    quitterMessage: 'Ce que vous avez écrit sera perdu.',
    quitterOui: 'Abandonner',
    quitterNon: 'Continuer',
    tropImages: 'Maximum atteint : 5 images.',
    imageTropGrosse: 'Image trop lourde, même réduite.',
    imageIllisible: "Ce fichier n'est pas une image lisible.",
    collerVide: 'Aucune image dans le presse-papiers.',
  );

  static const en = YsdadCommentaireTextes(
    infoBulle: 'Send a comment to the developer',
    titre: 'Comment',
    sousTitre: 'Help us improve this app.',
    choisirType: 'Select a comment type',
    types: {
      TypeCommentaire.autre: 'Other',
      TypeCommentaire.urgence: 'Urgent',
      TypeCommentaire.fauteDeFrappe: 'Typo',
      TypeCommentaire.bogue: 'Bug',
      TypeCommentaire.erreur: 'Error',
      TypeCommentaire.amelioration: 'Improvement',
    },
    champCommentaire: 'Comment',
    indiceCommentaire: 'Describe your comment…',
    aideMinimum: 'At least 3 characters.',
    imagesJointes: 'Attached images',
    facultatif: '(optional)',
    photo: 'Photo',
    fichier: 'File',
    coller: 'Paste',
    zoneDepot: 'Drag and drop an image here, or Ctrl+V to paste',
    positionGps: 'GPS position',
    positionEnCours: 'Finding position…',
    positionAbsente: 'Position not available',
    annuler: 'Cancel',
    envoyer: 'Send',
    aideEnvoyer: 'Select a type and enter a comment (min. 3 characters)',
    merciTitre: 'Comment sent',
    merciMessage: 'Thank you! The developer received your comment.',
    erreurTitre: 'Could not send',
    erreurMessage:
        'The comment could not be sent. You can try again or send it by email.',
    envoyerParCourriel: 'Send by email',
    fermer: 'Close',
    quitterTitre: 'Discard this comment?',
    quitterMessage: 'What you wrote will be lost.',
    quitterOui: 'Discard',
    quitterNon: 'Keep editing',
    tropImages: 'Limit reached: 5 images.',
    imageTropGrosse: 'Image too large, even reduced.',
    imageIllisible: 'This file is not a readable image.',
    collerVide: 'No image in the clipboard.',
  );

  static const es = YsdadCommentaireTextes(
    infoBulle: 'Enviar un comentario al programador',
    titre: 'Comentario',
    sousTitre: 'Ayúdenos a mejorar esta aplicación.',
    choisirType: 'Seleccione un tipo de comentario',
    types: {
      TypeCommentaire.autre: 'Otro',
      TypeCommentaire.urgence: 'Urgencia',
      TypeCommentaire.fauteDeFrappe: 'Errata',
      TypeCommentaire.bogue: 'Fallo',
      TypeCommentaire.erreur: 'Error',
      TypeCommentaire.amelioration: 'Mejora',
    },
    champCommentaire: 'Comentario',
    indiceCommentaire: 'Describa su comentario…',
    aideMinimum: 'Al menos 3 caracteres.',
    imagesJointes: 'Imágenes adjuntas',
    facultatif: '(opcional)',
    photo: 'Foto',
    fichier: 'Archivo',
    coller: 'Pegar',
    zoneDepot: 'Arrastre una imagen aquí, o Ctrl+V para pegar',
    positionGps: 'Posición GPS',
    positionEnCours: 'Buscando la posición…',
    positionAbsente: 'Posición no disponible',
    annuler: 'Cancelar',
    envoyer: 'Enviar',
    aideEnvoyer:
        'Seleccione un tipo y escriba un comentario (mín. 3 caracteres)',
    merciTitre: 'Comentario enviado',
    merciMessage: '¡Gracias! El programador recibió su comentario.',
    erreurTitre: 'No se pudo enviar',
    erreurMessage:
        'No se pudo enviar el comentario. Puede reintentar o enviarlo por correo.',
    envoyerParCourriel: 'Enviar por correo',
    fermer: 'Cerrar',
    quitterTitre: '¿Descartar el comentario?',
    quitterMessage: 'Lo que escribió se perderá.',
    quitterOui: 'Descartar',
    quitterNon: 'Seguir',
    tropImages: 'Límite alcanzado: 5 imágenes.',
    imageTropGrosse: 'Imagen demasiado pesada, incluso reducida.',
    imageIllisible: 'Este archivo no es una imagen legible.',
    collerVide: 'No hay imagen en el portapapeles.',
  );

  /// Textes selon la langue de l'appli (fr par défaut).
  static YsdadCommentaireTextes pourLangue(String? code) => switch (code) {
        'en' => en,
        'es' => es,
        _ => fr,
      };

  static YsdadCommentaireTextes de(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    return pourLangue(locale?.languageCode);
  }
}
