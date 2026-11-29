import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'dialogue.dart';
import 'modele.dart';

/// Envoie un commentaire (Firestore, serveur, courriel…). Lance une
/// exception en cas d'échec : la fenêtre propose alors de réessayer ou
/// d'envoyer par courriel.
typedef EnvoyeurCommentaire = Future<void> Function(CommentaireYsdad commentaire);

/// Renseignements ajoutés au commentaire au moment de l'envoi
/// (ex. identifiant anonyme, pseudo).
typedef InfosSupplementaires = Future<Map<String, Object?>> Function();

/// Bleu signature Ysdad 💙.
const Color kYsdadBleu = Color(0xFF1E6FD9);

/// Réglages du module, à faire une seule fois au démarrage de l'appli.
class YsdadCommentaire {
  YsdadCommentaire._();

  static YsdadCommentaireConfig? _config;

  /// Réglages courants (valeurs par défaut si [configurer] n'a pas été appelé).
  static YsdadCommentaireConfig get config =>
      _config ?? const YsdadCommentaireConfig(nomAppli: 'Appli Ysdad');

  /// Montre ou cache la bulle (ex. cachée pendant l'écran d'ouverture).
  static final ValueNotifier<bool> visible = ValueNotifier<bool>(true);

  /// Nom de la page courante, tenu à jour par [observateur].
  static final ValueNotifier<String?> pageCourante = ValueNotifier<String?>(null);

  /// À ajouter dans `navigatorObservers` de MaterialApp pour savoir de quelle
  /// page vient le commentaire (facultatif).
  static final NavigatorObserver observateur = _ObservateurPages();

  static void configurer({
    required String nomAppli,
    EnvoyeurCommentaire? envoyeur,
    GlobalKey<NavigatorState>? navigatorKey,
    Color couleur = kYsdadBleu,
    Color couleurIcone = Colors.white,
    double tailleBulle = 52,
    double opaciteBulle = 0.92,
    bool avecPosition = true,
    bool avecImages = true,
    int imagesMax = 5,
    int octetsMaxTotal = 850 * 1024,
    InfosSupplementaires? infosSupplementaires,
    String? langue = 'fr',
  }) {
    _config = YsdadCommentaireConfig(
      nomAppli: nomAppli,
      envoyeur: envoyeur,
      navigatorKey: navigatorKey,
      couleur: couleur,
      couleurIcone: couleurIcone,
      tailleBulle: tailleBulle,
      opaciteBulle: opaciteBulle,
      avecPosition: avecPosition,
      avecImages: avecImages,
      imagesMax: imagesMax,
      octetsMaxTotal: octetsMaxTotal,
      infosSupplementaires: infosSupplementaires,
      langue: langue,
    );
  }

  static bool _ouvert = false;

  /// Vrai pendant que la fenêtre Commentaire est ouverte.
  static bool get estOuvert => _ouvert;

  /// Ouvre la fenêtre Commentaire. [context] doit être sous le Navigator ;
  /// sinon on utilise `navigatorKey` des réglages.
  static Future<bool> ouvrir([BuildContext? context, String? page]) async {
    if (_ouvert) return false;
    final ctx = _contexteNavigateur(context);
    if (ctx == null) {
      debugPrint('ysdad_commentaire : aucun Navigator (donnez navigatorKey).');
      return false;
    }
    _ouvert = true;
    _ouvertNotifier.value = true;
    try {
      final envoye = await showDialog<bool>(
        context: ctx,
        barrierDismissible: false,
        builder: (_) => YsdadCommentaireDialogue(
          page: page ?? pageCourante.value,
        ),
      );
      return envoye ?? false;
    } finally {
      _ouvert = false;
      _ouvertNotifier.value = false;
    }
  }

  static final ValueNotifier<bool> _ouvertNotifier = ValueNotifier<bool>(false);

  /// Écoutable : vrai pendant que la fenêtre est ouverte (la bulle se cache).
  static ValueListenable<bool> get ouvertListenable => _ouvertNotifier;

  static BuildContext? _contexteNavigateur(BuildContext? context) {
    if (context != null) {
      final nav = Navigator.maybeOf(context);
      if (nav != null) return nav.overlay?.context ?? context;
    }
    final etat = config.navigatorKey?.currentState;
    return etat?.overlay?.context ?? config.navigatorKey?.currentContext;
  }
}

/// Valeurs des réglages.
class YsdadCommentaireConfig {
  const YsdadCommentaireConfig({
    required this.nomAppli,
    this.envoyeur,
    this.navigatorKey,
    this.couleur = kYsdadBleu,
    this.couleurIcone = Colors.white,
    this.tailleBulle = 52,
    this.opaciteBulle = 0.92,
    this.avecPosition = true,
    this.avecImages = true,
    this.imagesMax = 5,
    this.octetsMaxTotal = 850 * 1024,
    this.infosSupplementaires,
    this.langue = 'fr',
  });

  final String nomAppli;

  /// Sans envoyeur, le commentaire s'ouvre dans l'appli de courriel
  /// (adressé à 4ysdad@gmail.com).
  final EnvoyeurCommentaire? envoyeur;
  final GlobalKey<NavigatorState>? navigatorKey;
  final Color couleur;
  final Color couleurIcone;
  final double tailleBulle;
  final double opaciteBulle;
  final bool avecPosition;
  final bool avecImages;
  final int imagesMax;
  final int octetsMaxTotal;
  final InfosSupplementaires? infosSupplementaires;

  /// Langue imposée (fr, en, es). Français par défaut ; `null` = suivre la
  /// langue de l'appli (Localizations), pour une appli multilingue.
  final String? langue;
}

class _ObservateurPages extends NavigatorObserver {
  void _noter(Route<dynamic>? route) {
    if (route == null || route is PopupRoute) return;
    // Seules les routes nommées donnent un nom utile ; sinon « — ».
    final nom = route.settings.name;
    YsdadCommentaire.pageCourante.value = (nom != null && nom.isNotEmpty) ? nom : null;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _noter(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => _noter(newRoute);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _noter(previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _noter(previousRoute);
}
