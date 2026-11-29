import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'config.dart';
import 'envoyeurs.dart';
import 'images.dart';
import 'modele.dart';
import 'bulle.dart';
import 'presse_papiers.dart';
import 'textes.dart';

const _fondHaut = Color(0xFF14213D); // bleu marine
const _fondBas = Color(0xFF2A1B4D); // violet profond
const _vert = Color(0xFF2E9E4F);

/// Date de publication inscrite à la compilation (standard Ysdad).
const String _dateBuild = String.fromEnvironment('YSDAD_BUILD_DATE');

/// Fenêtre « Commentaire ». S'ouvre avec [YsdadCommentaire.ouvrir].
class YsdadCommentaireDialogue extends StatefulWidget {
  const YsdadCommentaireDialogue({super.key, this.page});

  final String? page;

  @override
  State<YsdadCommentaireDialogue> createState() => _YsdadCommentaireDialogueState();
}

class _YsdadCommentaireDialogueState extends State<YsdadCommentaireDialogue> {
  final _texte = TextEditingController();
  final _ecouteur = EcouteurImagesWeb();
  final _images = <ImageJointe>[];

  TypeCommentaire? _type;
  PositionCommentaire? _position;
  bool _chercheRecherche = false;
  bool _envoi = false;
  bool _survol = false;
  int _traitements = 0;
  String? _avis;
  bool _texteTouche = false;

  YsdadCommentaireConfig get _cfg => YsdadCommentaire.config;

  YsdadCommentaireTextes get _t => _cfg.langue != null
      ? YsdadCommentaireTextes.pourLangue(_cfg.langue)
      : YsdadCommentaireTextes.de(context);

  @override
  void initState() {
    super.initState();
    _texte.addListener(() => setState(() {}));
    if (_cfg.avecPosition) _chercherPosition();
    if (_cfg.avecImages && EcouteurImagesWeb.disponible) {
      _ecouteur.demarrer(
        surImage: _ajouterOctets,
        surSurvol: (s) {
          if (mounted && s != _survol) setState(() => _survol = s);
        },
      );
    }
  }

  @override
  void dispose() {
    _ecouteur.arreter();
    _texte.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- GPS

  Future<void> _chercherPosition() async {
    setState(() => _chercheRecherche = true);
    try {
      if (!kIsWeb && !await Geolocator.isLocationServiceEnabled()) return;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 8),
        ),
      );
      if (mounted) {
        setState(() => _position = PositionCommentaire(
              latitude: p.latitude,
              longitude: p.longitude,
              precision: p.accuracy,
            ));
      }
    } catch (e) {
      debugPrint('ysdad_commentaire : position indisponible ($e)');
    } finally {
      if (mounted) setState(() => _chercheRecherche = false);
    }
  }

  // ------------------------------------------------------------- images

  int get _octetsTotal => _images.fold(0, (s, i) => s + i.taille);

  void _montrerAvis(String texte) {
    setState(() => _avis = texte);
    Future<void>.delayed(const Duration(seconds: 4), () {
      if (mounted && _avis == texte) setState(() => _avis = null);
    });
  }

  Future<void> _ajouterOctets(Uint8List octets, String nom) async {
    if (!mounted) return;
    if (_images.length + _traitements >= _cfg.imagesMax) {
      _montrerAvis(_t.tropImages);
      return;
    }
    setState(() => _traitements++);
    try {
      final r = await reduireImage(octets, nom);
      if (!mounted) return;
      if (r.image == null) {
        _montrerAvis(r.probleme == ProblemeImage.illisible
            ? _t.imageIllisible
            : _t.imageTropGrosse);
      } else if (_octetsTotal + r.image!.taille > _cfg.octetsMaxTotal) {
        _montrerAvis(_t.imageTropGrosse);
      } else {
        setState(() => _images.add(r.image!));
      }
    } finally {
      if (mounted) setState(() => _traitements--);
    }
  }

  Future<void> _photo() async {
    try {
      final x = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (x != null) await _ajouterOctets(await x.readAsBytes(), x.name);
    } catch (e) {
      debugPrint('ysdad_commentaire : photo impossible ($e)');
    }
  }

  Future<void> _fichier() async {
    try {
      final liste = await ImagePicker().pickMultiImage(
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      for (final x in liste) {
        await _ajouterOctets(await x.readAsBytes(), x.name);
      }
    } catch (e) {
      debugPrint('ysdad_commentaire : choix de fichier impossible ($e)');
    }
  }

  Future<void> _coller() async {
    final n = await _ecouteur.collerDepuisPressePapiers(_ajouterOctets);
    if (n == 0 && mounted) _montrerAvis(_t.collerVide);
  }

  // -------------------------------------------------------------- envoi

  bool get _texteValide => _texte.text.trim().length >= 3;
  bool get _peutEnvoyer =>
      _type != null && _texteValide && !_envoi && _traitements == 0;
  bool get _modifie => _type != null || _texte.text.trim().isNotEmpty || _images.isNotEmpty;

  Future<CommentaireYsdad> _construire() async {
    final langue = _cfg.langue ?? Localizations.maybeLocaleOf(context)?.languageCode;
    final typeLibelle = _t.types[_type!] ?? _type!.code;
    var version = '';
    try {
      final info = await PackageInfo.fromPlatform();
      version = info.buildNumber.isEmpty
          ? info.version
          : '${info.version}+${info.buildNumber}';
    } catch (_) {}
    Map<String, Object?> extra = const {};
    if (_cfg.infosSupplementaires != null) {
      try {
        extra = await _cfg.infosSupplementaires!();
      } catch (_) {}
    }
    return CommentaireYsdad(
      appli: _cfg.nomAppli,
      version: version.isEmpty ? '?' : version,
      dateBuild: _dateBuild.isEmpty ? null : _dateBuild,
      plateforme: _plateforme(),
      type: _type!,
      typeLibelle: typeLibelle,
      texte: _texte.text.trim(),
      dateHeure: DateTime.now(),
      page: widget.page,
      langue: langue,
      position: _position,
      images: List.unmodifiable(_images),
      extra: extra,
    );
  }

  static String _plateforme() {
    final os = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'Android',
      TargetPlatform.iOS => 'iOS',
      TargetPlatform.windows => 'Windows',
      TargetPlatform.macOS => 'macOS',
      TargetPlatform.linux => 'Linux',
      TargetPlatform.fuchsia => 'Fuchsia',
    };
    return kIsWeb ? 'Web ($os)' : os;
  }

  Future<void> _envoyer() async {
    if (!_peutEnvoyer) return;
    setState(() => _envoi = true);
    CommentaireYsdad? c;
    try {
      c = await _construire();
      final envoyeur = _cfg.envoyeur ?? envoyerParCourrielMailto;
      await envoyeur(c).timeout(const Duration(seconds: 30));
      if (!mounted) return;
      await _message(_t.merciTitre, _t.merciMessage, Icons.check_circle, _vert);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('ysdad_commentaire : envoi impossible ($e)');
      if (!mounted) return;
      final parCourriel = await _erreur();
      if (parCourriel == true && c != null) {
        try {
          await envoyerParCourrielMailto(c);
          if (mounted) Navigator.of(context).pop(true);
        } catch (_) {}
      }
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  Future<void> _message(String titre, String texte, IconData icone, Color couleur) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(icone, color: couleur, size: 40),
        title: Text(titre),
        content: Text(texte),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(_t.fermer),
          ),
        ],
      ),
    );
  }

  Future<bool?> _erreur() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.error_outline, color: Color(0xFFD32F2F), size: 40),
        title: Text(_t.erreurTitre),
        content: Text(_t.erreurMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(_t.fermer),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.email_outlined),
            label: Text(_t.envoyerParCourriel),
          ),
        ],
      ),
    );
  }

  Future<void> _annuler() async {
    if (!_modifie) {
      Navigator.of(context).pop(false);
      return;
    }
    final quitter = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_t.quitterTitre),
        content: Text(_t.quitterMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(_t.quitterNon),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD32F2F)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(_t.quitterOui),
          ),
        ],
      ),
    );
    if (quitter == true && mounted) Navigator.of(context).pop(false);
  }

  // ---------------------------------------------------------------- vue

  @override
  Widget build(BuildContext context) {
    final t = _t;
    final accent = _cfg.couleur;
    final theme = Theme.of(context);
    final sombre = theme.copyWith(
      colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.black.withValues(alpha: 0.25),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: accent, width: 2),
        ),
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
      ),
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (aFerme, _) {
        if (!aFerme && !_envoi) _annuler();
      },
      child: Theme(
        data: sombre,
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_fondHaut, _fondBas],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: accent, width: 2),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: DefaultTextStyle(
                  style: const TextStyle(color: Colors.white),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _entete(t, accent),
                      const SizedBox(height: 16),
                      _choixType(t),
                      const SizedBox(height: 14),
                      _champTexte(t),
                      if (_cfg.avecImages) ...[
                        const SizedBox(height: 14),
                        _zoneImages(t, accent),
                      ],
                      if (_cfg.avecPosition) ...[
                        const SizedBox(height: 14),
                        _lignePosition(t),
                      ],
                      if (_avis != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _avis!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFFFFD54F), fontSize: 13),
                        ),
                      ],
                      const SizedBox(height: 18),
                      _boutons(t),
                      if (!_peutEnvoyer && !_envoi)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '⚠️ ${t.aideEnvoyer}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _entete(YsdadCommentaireTextes t, Color accent) {
    return Row(
      children: [
        IconeCommentaireIntegree(couleur: accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.titre,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              Text(t.sousTitre, style: const TextStyle(fontSize: 13, color: Colors.white70)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _choixType(YsdadCommentaireTextes t) {
    return DropdownButtonFormField<TypeCommentaire>(
      initialValue: _type,
      isExpanded: true,
      dropdownColor: _fondHaut,
      decoration: InputDecoration(labelText: t.choisirType),
      hint: Text(t.choisirType, style: const TextStyle(color: Colors.white54)),
      items: [
        for (final ty in TypeCommentaire.values)
          DropdownMenuItem(
            value: ty,
            child: Text('${ty.emoji}  ${t.types[ty]}', style: const TextStyle(color: Colors.white)),
          ),
      ],
      onChanged: _envoi ? null : (v) => setState(() => _type = v),
    );
  }

  Widget _champTexte(YsdadCommentaireTextes t) {
    final montrerErreur = _texteTouche && !_texteValide;
    return Focus(
      onFocusChange: (f) {
        if (!f) setState(() => _texteTouche = true);
      },
      child: TextField(
        controller: _texte,
        enabled: !_envoi,
        minLines: 4,
        maxLines: 8,
        maxLength: 4000,
        style: const TextStyle(color: Colors.white),
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: t.champCommentaire,
          hintText: t.indiceCommentaire,
          alignLabelWithHint: true,
          helperText: montrerErreur ? null : t.aideMinimum,
          helperStyle: const TextStyle(color: Colors.white54),
          errorText: montrerErreur ? t.aideMinimum : null,
        ),
        onChanged: (_) {
          if (!_texteTouche && _texte.text.length >= 3) _texteTouche = true;
        },
      ),
    );
  }

  Widget _zoneImages(YsdadCommentaireTextes t, Color accent) {
    final web = EcouteurImagesWeb.disponible;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _survol ? accent.withValues(alpha: 0.25) : Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _survol ? accent : Colors.white24,
          width: _survol ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(
                text: '🖼️ ${t.imagesJointes} ',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              TextSpan(
                text: '${t.facultatif}  ${_images.length}/${_cfg.imagesMax}',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _boutonImage(Icons.photo_camera, t.photo, _photo),
              _boutonImage(Icons.attach_file, t.fichier, _fichier),
              if (web) _boutonImage(Icons.content_paste, t.coller, _coller),
            ],
          ),
          if (web) ...[
            const SizedBox(height: 8),
            Text(
              t.zoneDepot,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
          if (_images.isNotEmpty || _traitements > 0) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _images.length; i++) _vignette(i),
                for (var i = 0; i < _traitements; i++)
                  const SizedBox(
                    width: 72,
                    height: 72,
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _boutonImage(IconData icone, String libelle, VoidCallback action) {
    final actif = !_envoi && _images.length < _cfg.imagesMax;
    return OutlinedButton.icon(
      onPressed: actif ? action : null,
      icon: Icon(icone, size: 18),
      label: Text(libelle),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white38),
      ),
    );
  }

  Widget _vignette(int i) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(_images[i].octets, width: 72, height: 72, fit: BoxFit.cover),
        ),
        Positioned(
          right: -6,
          top: -6,
          child: GestureDetector(
            onTap: _envoi ? null : () => setState(() => _images.removeAt(i)),
            child: Container(
              decoration: const BoxDecoration(color: Color(0xFFD32F2F), shape: BoxShape.circle),
              padding: const EdgeInsets.all(2),
              child: const Icon(Icons.close, size: 16, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _lignePosition(YsdadCommentaireTextes t) {
    final texte = _chercheRecherche
        ? t.positionEnCours
        : (_position?.texte ?? t.positionAbsente);
    return Row(
      children: [
        const Text('📍 '),
        Text('${t.positionGps} : ', style: const TextStyle(fontWeight: FontWeight.w600)),
        Expanded(
          child: Text(texte, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        ),
      ],
    );
  }

  Widget _boutons(YsdadCommentaireTextes t) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _envoi ? null : _annuler,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white54),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(t.annuler),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            onPressed: _peutEnvoyer ? _envoyer : null,
            style: FilledButton.styleFrom(
              backgroundColor: _vert,
              disabledBackgroundColor: _vert.withValues(alpha: 0.35),
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white54,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _envoi
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(t.envoyer, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}

/// Petite icône du titre (même dessin que la bulle).
class IconeCommentaireIntegree extends StatelessWidget {
  const IconeCommentaireIntegree({super.key, required this.couleur});

  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: PhylactereEngrenage(taille: 26, couleurEngrenage: couleur),
    );
  }
}
