import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ysdad_commentaire/ysdad_commentaire.dart';

void main() {
  final cle = GlobalKey<NavigatorState>();
  final recus = <CommentaireYsdad>[];

  setUp(() {
    recus.clear();
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Test',
      packageName: 'test',
      version: '1.2.3',
      buildNumber: '45',
      buildSignature: '',
    );
    YsdadCommentaire.visible.value = true;
    YsdadCommentaire.configurer(
      nomAppli: 'Appli test',
      navigatorKey: cle,
      envoyeur: (c) async => recus.add(c),
      infosSupplementaires: () async => {'uid': 'abc'},
    );
  });

  Widget appli() => MaterialApp(
        navigatorKey: cle,
        builder: (context, child) => YsdadCommentaireOverlay(child: child),
        home: const Scaffold(body: Center(child: Text('Accueil'))),
      );

  testWidgets('la bulle flotte par-dessus l\'appli et se cache au besoin', (tester) async {
    await tester.pumpWidget(appli());
    await tester.pumpAndSettle();
    expect(find.byType(IconeCommentaireYsdad), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble), findsOneWidget);
    expect(find.byIcon(Icons.settings), findsOneWidget);

    YsdadCommentaire.visible.value = false;
    await tester.pump();
    expect(find.byType(IconeCommentaireYsdad), findsNothing);
  });

  testWidgets('la bulle se déplace et garde sa position', (tester) async {
    await tester.pumpWidget(appli());
    await tester.pumpAndSettle();
    final avant = tester.getCenter(find.byType(IconeCommentaireYsdad));
    await tester.drag(find.byType(IconeCommentaireYsdad), const Offset(-200, -150));
    await tester.pumpAndSettle();
    final apres = tester.getCenter(find.byType(IconeCommentaireYsdad));
    expect(apres.dx, lessThan(avant.dx - 100));
    expect(apres.dy, lessThan(avant.dy - 100));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('ysdad_commentaire_global_x'), isNotNull);
  });

  testWidgets('Envoyer reste désactivé tant que type et texte sont invalides, puis envoie', (tester) async {
    await tester.pumpWidget(appli());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(IconeCommentaireYsdad));
    await tester.pumpAndSettle();
    expect(find.text('Commentaire'), findsWidgets);
    expect(find.text('Aidez-nous à améliorer cette application.'), findsOneWidget);
    // La bulle est cachée pendant que la fenêtre est ouverte.
    expect(find.byType(IconeCommentaireYsdad), findsNothing);

    FilledButton envoyer() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Envoyer'));
    expect(envoyer().onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'ab');
    await tester.pump();
    expect(envoyer().onPressed, isNull);

    await tester.tap(find.byType(DropdownButtonFormField<TypeCommentaire>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('🐛  Bogue').last);
    await tester.pumpAndSettle();
    expect(envoyer().onPressed, isNull, reason: 'texte trop court');

    await tester.enterText(find.byType(TextField), 'Le dé reste bloqué');
    await tester.pump();
    expect(envoyer().onPressed, isNotNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Envoyer'));
    // Le petit sablier tourne derrière le message : pas de pumpAndSettle.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(recus, hasLength(1));
    final c = recus.single;
    expect(c.appli, 'Appli test');
    expect(c.version, '1.2.3+45');
    expect(c.type, TypeCommentaire.bogue);
    expect(c.texte, 'Le dé reste bloqué');
    expect(c.extra['uid'], 'abc');
    expect(c.sujet, '[Appli test] 🐛 Bogue — 1.2.3+45');
    expect(c.versMap()['destinataire'], '4ysdad@gmail.com');
    expect(c.versMap().containsKey('position'), isFalse);
    expect(c.versTexte(), isNot(contains('Position GPS')));

    expect(find.text('Commentaire envoyé'), findsOneWidget);
    await tester.tap(find.text('Fermer'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(YsdadCommentaireDialogue), findsNothing);
    expect(find.byType(IconeCommentaireYsdad), findsOneWidget);
  });

  test('textes en anglais et en espagnol', () {
    expect(YsdadCommentaireTextes.pourLangue('en').envoyer, 'Send');
    expect(YsdadCommentaireTextes.pourLangue('es').annuler, 'Cancelar');
    expect(YsdadCommentaireTextes.pourLangue('de').envoyer, 'Envoyer');
    for (final t in [YsdadCommentaireTextes.fr, YsdadCommentaireTextes.en, YsdadCommentaireTextes.es]) {
      expect(t.types.keys.toSet(), TypeCommentaire.values.toSet());
    }
  });
}
