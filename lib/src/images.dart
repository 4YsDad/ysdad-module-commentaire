import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import 'modele.dart';

/// Résultat d'une réduction d'image.
enum ProblemeImage { illisible, tropGrosse }

class ImageReduite {
  const ImageReduite.ok(ImageJointe this.image) : probleme = null;
  const ImageReduite.erreur(ProblemeImage this.probleme) : image = null;

  final ImageJointe? image;
  final ProblemeImage? probleme;
}

/// Réduit une image à [cote] px au plus (côté le plus long), en JPEG.
///
/// Les images restent légères (≈ 100 à 250 Ko) pour tenir dans un seul
/// document Firestore (1 Mo) et dans un courriel.
Future<ImageReduite> reduireImage(
  Uint8List octets,
  String nom, {
  int cote = 1280,
  int qualite = 72,
  int octetsMax = 400 * 1024,
}) async {
  final Uint8List? jpeg = kIsWeb
      ? _reduire(_Demande(octets, cote, qualite, octetsMax))
      : await compute(_reduire, _Demande(octets, cote, qualite, octetsMax));
  if (jpeg == null) {
    return const ImageReduite.erreur(ProblemeImage.illisible);
  }
  if (jpeg.isEmpty) {
    return const ImageReduite.erreur(ProblemeImage.tropGrosse);
  }
  final base = nom.contains('.') ? nom.substring(0, nom.lastIndexOf('.')) : nom;
  return ImageReduite.ok(
    ImageJointe(nom: '${base.isEmpty ? 'image' : base}.jpg', octets: jpeg),
  );
}

class _Demande {
  const _Demande(this.octets, this.cote, this.qualite, this.octetsMax);
  final Uint8List octets;
  final int cote;
  final int qualite;
  final int octetsMax;
}

/// null = illisible ; vide = trop grosse.
Uint8List? _reduire(_Demande d) {
  img.Image? image;
  try {
    image = img.decodeImage(d.octets);
  } catch (_) {
    image = null;
  }
  if (image == null) return null;
  image = img.bakeOrientation(image);
  var cote = d.cote;
  var qualite = d.qualite;
  for (var essai = 0; essai < 4; essai++) {
    var travail = image;
    final plusLong = travail.width > travail.height ? travail.width : travail.height;
    if (plusLong > cote) {
      travail = travail.width >= travail.height
          ? img.copyResize(travail, width: cote, interpolation: img.Interpolation.average)
          : img.copyResize(travail, height: cote, interpolation: img.Interpolation.average);
    }
    if (travail.hasAlpha) {
      // JPEG sans transparence : fond blanc.
      final fond = img.Image(width: travail.width, height: travail.height)
        ..clear(img.ColorRgb8(255, 255, 255));
      travail = img.compositeImage(fond, travail);
    }
    final jpeg = Uint8List.fromList(img.encodeJpg(travail, quality: qualite));
    if (jpeg.lengthInBytes <= d.octetsMax) return jpeg;
    cote = (cote * 0.75).round();
    qualite = (qualite - 8).clamp(40, 95);
  }
  return Uint8List(0);
}
