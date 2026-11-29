import 'dart:typed_data';

const bool disponible = false;

class EcouteurImpl {
  void demarrer({
    required void Function(Uint8List octets, String nom) surImage,
    required void Function(bool survol) surSurvol,
  }) {}

  void arreter() {}
}

Future<int> collerDepuisPressePapiers(
  void Function(Uint8List octets, String nom) surImage,
) async =>
    0;
