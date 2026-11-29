import 'package:url_launcher/url_launcher.dart';

import 'modele.dart';

/// Ouvre l'appli de courriel de l'usager, avec un message prêt pour
/// 4ysdad@gmail.com. Les images ne peuvent pas être jointes de cette façon.
///
/// Sert de solution de secours quand l'envoi direct échoue, ou d'envoyeur
/// principal pour une appli sans serveur.
Future<void> envoyerParCourrielMailto(CommentaireYsdad c) async {
  final uri = Uri(
    scheme: 'mailto',
    path: kYsdadCourrielProgrammeur,
    query: _encoder({'subject': c.sujet, 'body': c.versTexte()}),
  );
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok) {
    throw Exception("Aucune appli de courriel n'a pu être ouverte.");
  }
}

String _encoder(Map<String, String> params) => params.entries
    .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
    .join('&');
