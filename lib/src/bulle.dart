import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'textes.dart';

/// Bulle Commentaire en avant-plan de TOUTE l'appli.
///
/// À placer dans `MaterialApp.builder` :
/// ```dart
/// builder: (context, child) => YsdadCommentaireOverlay(child: child),
/// ```
/// Donnez aussi `navigatorKey` à [YsdadCommentaire.configurer] (et au
/// MaterialApp) pour que la bulle puisse ouvrir la fenêtre.
class YsdadCommentaireOverlay extends StatelessWidget {
  const YsdadCommentaireOverlay({super.key, required this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child ?? const SizedBox.shrink(),
        const _ZoneBulle(cle: 'global'),
      ],
    );
  }
}

/// Bulle Commentaire pour UNE page, à placer dans le `Stack` de la page
/// (quand l'avant-plan global n'est pas voulu).
class YsdadBoutonCommentaire extends StatelessWidget {
  const YsdadBoutonCommentaire({super.key, this.page, this.cle = 'page'});

  /// Nom de la page, envoyé avec le commentaire.
  final String? page;

  /// Clé de mémorisation de la position. Même clé = même position partout.
  final String cle;

  @override
  Widget build(BuildContext context) => _ZoneBulle(cle: cle, page: page);
}

class _ZoneBulle extends StatefulWidget {
  const _ZoneBulle({required this.cle, this.page});

  final String cle;
  final String? page;

  @override
  State<_ZoneBulle> createState() => _ZoneBulleState();
}

class _ZoneBulleState extends State<_ZoneBulle> {
  /// Position en fractions de la zone (0 à 1), pour suivre les rotations.
  double? _fx;
  double? _fy;
  bool _glisse = false;

  String get _cleX => 'ysdad_commentaire_${widget.cle}_x';
  String get _cleY => 'ysdad_commentaire_${widget.cle}_y';

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final x = prefs.getDouble(_cleX);
      final y = prefs.getDouble(_cleY);
      if (!mounted || x == null || y == null) return;
      setState(() {
        _fx = x.clamp(0.0, 1.0);
        _fy = y.clamp(0.0, 1.0);
      });
    } catch (_) {
      // Position par défaut si les préférences sont indisponibles.
    }
  }

  Future<void> _sauver() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_fx != null) await prefs.setDouble(_cleX, _fx!);
      if (_fy != null) await prefs.setDouble(_cleY, _fy!);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: YsdadCommentaire.visible,
      builder: (context, visible, _) => ValueListenableBuilder<bool>(
        valueListenable: YsdadCommentaire.ouvertListenable,
        builder: (context, ouvert, _) {
          if (!visible || ouvert) return const SizedBox.shrink();
          return Positioned.fill(child: _zone(context));
        },
      ),
    );
  }

  Widget _zone(BuildContext context) {
    final cfg = YsdadCommentaire.config;
    final taille = cfg.tailleBulle;
    final marges = MediaQuery.maybePaddingOf(context) ?? EdgeInsets.zero;
    final textes = cfg.langue != null
        ? YsdadCommentaireTextes.pourLangue(cfg.langue)
        : YsdadCommentaireTextes.de(context);
    return LayoutBuilder(
      builder: (context, c) {
        final minX = marges.left + 4;
        final minY = marges.top + 4;
        final maxX = (c.maxWidth - taille - marges.right - 4).clamp(minX, double.infinity);
        final maxY = (c.maxHeight - taille - marges.bottom - 4).clamp(minY, double.infinity);
        // Par défaut : à droite, un peu au-dessus du bas.
        final fx = _fx ?? 1.0;
        final fy = _fy ?? 0.82;
        final left = minX + (maxX - minX) * fx;
        final top = minY + (maxY - minY) * fy;
        return Stack(
          children: [
            Positioned(
              left: left,
              top: top,
              child: Semantics(
                button: true,
                label: textes.infoBulle,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => YsdadCommentaire.ouvrir(context, widget.page),
                  onPanStart: (_) => setState(() => _glisse = true),
                  onPanUpdate: (d) {
                    final largeur = maxX - minX;
                    final hauteur = maxY - minY;
                    setState(() {
                      final nx = (left + d.delta.dx).clamp(minX, maxX);
                      final ny = (top + d.delta.dy).clamp(minY, maxY);
                      _fx = largeur <= 0 ? 1.0 : (nx - minX) / largeur;
                      _fy = hauteur <= 0 ? 1.0 : (ny - minY) / hauteur;
                    });
                  },
                  onPanEnd: (_) {
                    setState(() => _glisse = false);
                    _sauver();
                  },
                  child: IconeCommentaireYsdad(
                    taille: taille,
                    couleur: cfg.couleur,
                    couleurIcone: cfg.couleurIcone,
                    opacite: _glisse ? 1.0 : cfg.opaciteBulle,
                    souleve: _glisse,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Icône ronde avec un phylactère blanc contenant une roue d'engrenage.
class IconeCommentaireYsdad extends StatelessWidget {
  const IconeCommentaireYsdad({
    super.key,
    this.taille = 52,
    this.couleur = kYsdadBleu,
    this.couleurIcone = Colors.white,
    this.opacite = 1.0,
    this.souleve = false,
  });

  final double taille;
  final Color couleur;
  final Color couleurIcone;
  final double opacite;
  final bool souleve;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: opacite,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 150),
        scale: souleve ? 1.12 : 1.0,
        child: Container(
          width: taille,
          height: taille,
          decoration: BoxDecoration(
            color: couleur,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: souleve ? 0.45 : 0.35),
                blurRadius: souleve ? 14 : 8,
                offset: const Offset(2, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: PhylactereEngrenage(
            taille: taille * 0.6,
            couleurBulle: couleurIcone,
            couleurEngrenage: couleur,
          ),
        ),
      ),
    );
  }
}

/// Phylactère (bulle de dialogue) avec une roue d'engrenage au centre.
///
/// Bulle de couleur [couleurBulle] (blanc par défaut) et engrenage de couleur
/// [couleurEngrenage] (bleu Ysdad par défaut). Net à toutes les tailles
/// (icônes vectorielles Material).
class PhylactereEngrenage extends StatelessWidget {
  const PhylactereEngrenage({
    super.key,
    this.taille = 28,
    this.couleurBulle = Colors.white,
    this.couleurEngrenage = kYsdadBleu,
  });

  final double taille;
  final Color couleurBulle;
  final Color couleurEngrenage;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: taille,
      height: taille,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.chat_bubble, size: taille, color: couleurBulle),
          // La partie ronde de la bulle est un peu au-dessus du centre
          // (la pointe est en bas à gauche).
          Positioned(
            top: taille * 0.14,
            child: Icon(Icons.settings, size: taille * 0.52, color: couleurEngrenage),
          ),
        ],
      ),
    );
  }
}
