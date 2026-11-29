import 'dart:typed_data';

/// Adresse qui reçoit tous les commentaires des usagers (standard Ysdad).
/// Ne jamais exposer l'adresse personnelle.
const String kYsdadCourrielProgrammeur = '4ysdad@gmail.com';

/// Types de commentaires, dans l'ordre du modèle Ciné-Surveillance.
enum TypeCommentaire {
  autre('autre', '💬'),
  urgence('urgence', '🚨'),
  fauteDeFrappe('faute_de_frappe', '✏️'),
  bogue('bogue', '🐛'),
  erreur('erreur', '❌'),
  amelioration('amelioration', '✨');

  const TypeCommentaire(this.code, this.emoji);

  /// Code stable enregistré (Firestore, courriel).
  final String code;
  final String emoji;
}

/// Une image jointe, déjà réduite (JPEG en général).
class ImageJointe {
  const ImageJointe({
    required this.nom,
    required this.octets,
    this.mime = 'image/jpeg',
  });

  final String nom;
  final Uint8List octets;
  final String mime;

  int get taille => octets.lengthInBytes;
}

/// Position GPS au moment du commentaire.
class PositionCommentaire {
  const PositionCommentaire({
    required this.latitude,
    required this.longitude,
    this.precision,
  });

  final double latitude;
  final double longitude;

  /// Précision en mètres, si connue.
  final double? precision;

  String get texte =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  Uri get lienCarte =>
      Uri.parse('https://www.google.com/maps?q=$latitude,$longitude');

  Map<String, Object?> versMap() => {
        'latitude': latitude,
        'longitude': longitude,
        'precision': precision,
      };
}

/// Tout ce que l'usager envoie, avec le contexte de l'appli.
class CommentaireYsdad {
  const CommentaireYsdad({
    required this.appli,
    required this.version,
    required this.plateforme,
    required this.type,
    required this.typeLibelle,
    required this.texte,
    required this.dateHeure,
    this.dateBuild,
    this.page,
    this.langue,
    this.position,
    this.images = const [],
    this.extra = const {},
  });

  /// Nom de l'appli (ex. « Jeu du 12 »).
  final String appli;

  /// Version et numéro de build (ex. « 1.1.0+6 »).
  final String version;

  /// Date de publication (`YSDAD_BUILD_DATE`), si connue.
  final String? dateBuild;

  /// Plateforme (ex. « Android », « Web (Android) »).
  final String plateforme;

  final TypeCommentaire type;

  /// Libellé du type dans la langue de l'usager.
  final String typeLibelle;

  final String texte;
  final DateTime dateHeure;

  /// Page ou écran d'où vient le commentaire, si connu.
  final String? page;

  /// Langue de l'appli (ex. « fr »).
  final String? langue;

  final PositionCommentaire? position;
  final List<ImageJointe> images;

  /// Renseignements fournis par l'appli (ex. identifiant, pseudo).
  final Map<String, Object?> extra;

  /// Sujet du courriel, ex. « [Jeu du 12] 🐛 Bogue — 1.1.0+6 ».
  String get sujet => '[$appli] ${type.emoji} $typeLibelle — $version';

  /// Données prêtes pour Firestore (ou une autre base).
  ///
  /// [octets] convertit les octets des images (ex. `Blob.new` de
  /// cloud_firestore). Sans [octets], les images ne sont pas incluses.
  Map<String, Object?> versMap({Object Function(Uint8List octets)? octets}) {
    return {
      'destinataire': kYsdadCourrielProgrammeur,
      'appli': appli,
      'version': version,
      'dateBuild': dateBuild,
      'plateforme': plateforme,
      'type': type.code,
      'typeLibelle': typeLibelle,
      'emoji': type.emoji,
      'texte': texte,
      'page': page,
      'langue': langue,
      'position': position?.versMap(),
      'dateHeureAppareil': dateHeure.toIso8601String(),
      'nombreImages': images.length,
      'images': octets == null
          ? const <Object>[]
          : [
              for (final i in images)
                {
                  'nom': i.nom,
                  'mime': i.mime,
                  'taille': i.taille,
                  'octets': octets(i.octets),
                },
            ],
      'extra': extra,
    };
  }

  /// Texte brut (pour un courriel ouvert dans l'appli de courriel).
  String versTexte() {
    final b = StringBuffer()
      ..writeln('${type.emoji} $typeLibelle')
      ..writeln()
      ..writeln(texte)
      ..writeln()
      ..writeln('— — —')
      ..writeln('Appli : $appli')
      ..writeln('Version : $version${dateBuild != null ? ' (publiée $dateBuild)' : ''}')
      ..writeln('Plateforme : $plateforme');
    if (page != null) b.writeln('Page : $page');
    if (langue != null) b.writeln('Langue : $langue');
    b.writeln('Position GPS : ${position?.texte ?? 'non disponible'}');
    if (position != null) b.writeln(position!.lienCarte);
    if (images.isNotEmpty) {
      b.writeln('Images : ${images.length} (non jointes à ce courriel)');
    }
    for (final e in extra.entries) {
      b.writeln('${e.key} : ${e.value}');
    }
    b.writeln('Date : ${dateHeure.toIso8601String()}');
    return b.toString();
  }
}
