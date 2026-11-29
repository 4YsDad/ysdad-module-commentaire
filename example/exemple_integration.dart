// Exemple minimal à copier dans une appli (voir README pour l'envoi Firestore).
import 'package:flutter/material.dart';
import 'package:ysdad_commentaire/ysdad_commentaire.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() {
  YsdadCommentaire.configurer(nomAppli: 'Exemple', navigatorKey: navigatorKey);
  runApp(MaterialApp(
    navigatorKey: navigatorKey,
    navigatorObservers: [YsdadCommentaire.observateur],
    builder: (context, child) => YsdadCommentaireOverlay(child: child),
    home: const Scaffold(body: Center(child: Text('Touchez la bulle 💙'))),
  ));
}
