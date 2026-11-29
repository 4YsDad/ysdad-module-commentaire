import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

const bool disponible = true;

Future<void> _lireFichier(
  web.File fichier,
  void Function(Uint8List octets, String nom) surImage,
) async {
  final tampon = await fichier.arrayBuffer().toDart;
  surImage(tampon.toDart.asUint8List(), fichier.name);
}

class EcouteurImpl {
  JSFunction? _coller;
  JSFunction? _survol;
  JSFunction? _sortie;
  JSFunction? _depot;

  void demarrer({
    required void Function(Uint8List octets, String nom) surImage,
    required void Function(bool survol) surSurvol,
  }) {
    arreter();
    _coller = ((web.ClipboardEvent e) {
      final elements = e.clipboardData?.items;
      if (elements == null) return;
      var trouve = false;
      for (var i = 0; i < elements.length; i++) {
        final el = elements[i];
        if (el.kind == 'file' && el.type.startsWith('image/')) {
          final f = el.getAsFile();
          if (f != null) {
            trouve = true;
            _lireFichier(f, surImage);
          }
        }
      }
      // Laisser passer le collage de texte dans le champ Commentaire.
      if (trouve) e.preventDefault();
    }).toJS;
    _survol = ((web.DragEvent e) {
      e.preventDefault();
      surSurvol(true);
    }).toJS;
    _sortie = ((web.DragEvent e) {
      surSurvol(false);
    }).toJS;
    _depot = ((web.DragEvent e) {
      e.preventDefault();
      surSurvol(false);
      final fichiers = e.dataTransfer?.files;
      if (fichiers == null) return;
      for (var i = 0; i < fichiers.length; i++) {
        final f = fichiers.item(i);
        if (f != null && f.type.startsWith('image/')) {
          _lireFichier(f, surImage);
        }
      }
    }).toJS;
    web.document.addEventListener('paste', _coller);
    web.document.addEventListener('dragover', _survol);
    web.document.addEventListener('dragleave', _sortie);
    web.document.addEventListener('drop', _depot);
  }

  void arreter() {
    if (_coller != null) web.document.removeEventListener('paste', _coller);
    if (_survol != null) web.document.removeEventListener('dragover', _survol);
    if (_sortie != null) web.document.removeEventListener('dragleave', _sortie);
    if (_depot != null) web.document.removeEventListener('drop', _depot);
    _coller = _survol = _sortie = _depot = null;
  }
}

Future<int> collerDepuisPressePapiers(
  void Function(Uint8List octets, String nom) surImage,
) async {
  try {
    final elements = (await web.window.navigator.clipboard.read().toDart).toDart;
    var n = 0;
    for (final el in elements) {
      for (final t in el.types.toDart) {
        final type = t.toDart;
        if (type.startsWith('image/')) {
          final blob = await el.getType(type).toDart;
          final tampon = await blob.arrayBuffer().toDart;
          surImage(tampon.toDart.asUint8List(), 'image-collee.${type.split('/').last}');
          n++;
          break;
        }
      }
    }
    return n;
  } catch (_) {
    return 0;
  }
}
