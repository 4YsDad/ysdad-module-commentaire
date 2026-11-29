import 'dart:typed_data';

import 'presse_papiers_stub.dart'
    if (dart.library.js_interop) 'presse_papiers_web.dart' as impl;

/// Reçoit une image collée ou déposée.
typedef SurImageRecue = void Function(Uint8List octets, String nom);

/// Coller (Ctrl+V) et glisser-déposer d'images. Version web seulement ;
/// sans effet ailleurs.
class EcouteurImagesWeb {
  final impl.EcouteurImpl _impl = impl.EcouteurImpl();

  /// Vrai si coller / déposer est possible sur cette plateforme.
  static bool get disponible => impl.disponible;

  void demarrer({
    required SurImageRecue surImage,
    required void Function(bool survol) surSurvol,
  }) =>
      _impl.demarrer(surImage: surImage, surSurvol: surSurvol);

  void arreter() => _impl.arreter();

  /// Lit les images du presse-papiers (bouton « Coller »). Renvoie le nombre
  /// d'images trouvées.
  Future<int> collerDepuisPressePapiers(SurImageRecue surImage) =>
      impl.collerDepuisPressePapiers(surImage);
}
