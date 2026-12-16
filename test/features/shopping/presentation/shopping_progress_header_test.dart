import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/features/shopping/presentation/shopping_progress_header.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = AppL10n.fr,
    double width = 400,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(DonySpacing.base),
            child: child,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Color? segmentColor(WidgetTester tester, int i) {
    final box = tester.widget<Container>(
      find.byKey(Key('shopping-progress-segment-$i')),
    );
    return (box.decoration! as BoxDecoration).color;
  }

  testWidgets('étape 3 : « Étape 3 sur 6 », son titre, trois segments pleins', (
    tester,
  ) async {
    await pump(tester, const ShoppingProgressHeader(step: 3));

    expect(find.text('Étape 3 sur 6'), findsOneWidget);
    expect(find.text('Commandez chez le marchand'), findsOneWidget);
    final primary = AppTheme.light().colorScheme.primary;
    for (var i = 0; i < 6; i++) {
      final color = segmentColor(tester, i);
      if (i < 3) {
        expect(color, primary, reason: 'segment $i plein');
      } else {
        expect(color, isNot(primary), reason: 'segment $i vide');
      }
    }
  });

  testWidgets('lecteur d’écran : la phrase complète, une seule fois', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, const ShoppingProgressHeader(step: 3));

    expect(
      find.bySemanticsLabel('Étape 3 sur 6 : Commandez chez le marchand'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('titre par défaut de chaque étape', (tester) async {
    const titles = [
      'Votre panier',
      'Le voyageur répond',
      'Commandez chez le marchand',
      'Commande enregistrée',
      'Reçu par le voyageur',
      'En route vers votre destinataire',
    ];
    for (var step = 1; step <= 6; step++) {
      await pump(tester, ShoppingProgressHeader(step: step));
      expect(find.text('Étape $step sur 6'), findsOneWidget);
      expect(find.text(titles[step - 1]), findsOneWidget);
    }
  });

  testWidgets('chaque titre, en français', (tester) async {
    const expected = {
      ShoppingSenderTitle.cart: 'Votre panier',
      ShoppingSenderTitle.travelerReplies: 'Le voyageur répond',
      ShoppingSenderTitle.travelerConfirms: 'Le voyageur confirme',
      ShoppingSenderTitle.payTransport: 'À vous de régler le transport',
      ShoppingSenderTitle.orderAtStore: 'Commandez chez le marchand',
      ShoppingSenderTitle.orderSaved: 'Commande enregistrée',
      ShoppingSenderTitle.problem: 'Problème signalé',
      ShoppingSenderTitle.deferred: 'Reporté',
      ShoppingSenderTitle.received: 'Reçu par le voyageur',
      ShoppingSenderTitle.onTheWayToYou: 'En route vers vous',
      ShoppingSenderTitle.onTheWayToRecipient:
          'En route vers votre destinataire',
    };
    expect(expected.keys, containsAll(ShoppingSenderTitle.values));
    for (final MapEntry(key: title, value: text) in expected.entries) {
      await pump(tester, ShoppingProgressHeader(step: 2, title: title));
      expect(find.text(text), findsOneWidget, reason: title.name);
    }
  });

  testWidgets('colis reporté : « Reporté » à la place du titre', (
    tester,
  ) async {
    await pump(
      tester,
      const ShoppingProgressHeader(
        step: 4,
        title: ShoppingSenderTitle.deferred,
      ),
    );
    expect(find.text('Étape 4 sur 6'), findsOneWidget);
    expect(find.text('Reporté'), findsOneWidget);
    expect(find.text('Commande enregistrée'), findsNothing);
  });

  testWidgets('étape 0 : rien n’est rendu', (tester) async {
    await pump(tester, const ShoppingProgressHeader(step: 0));
    expect(find.textContaining('Étape'), findsNothing);
    expect(find.byKey(const Key('shopping-progress-segment-0')), findsNothing);
  });

  testWidgets('anglais : texte propre, différent du français', (tester) async {
    const expected = {
      ShoppingSenderTitle.travelerReplies: 'The traveler replies',
      ShoppingSenderTitle.travelerConfirms: 'The traveler confirms',
      ShoppingSenderTitle.payTransport: 'Your turn to pay for transport',
      ShoppingSenderTitle.onTheWayToYou: 'On its way to you',
      ShoppingSenderTitle.onTheWayToRecipient: 'On its way to your recipient',
    };
    for (final MapEntry(key: title, value: text) in expected.entries) {
      await pump(
        tester,
        ShoppingProgressHeader(step: 6, title: title),
        locale: AppL10n.en,
      );
      expect(find.text('Step 6 of 6'), findsOneWidget);
      expect(find.text(text), findsOneWidget, reason: title.name);
    }
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 dp ${locale.languageCode} : aucune étape ne déborde', (
      tester,
    ) async {
      for (var step = 1; step <= 6; step++) {
        for (final title in ShoppingSenderTitle.values) {
          await pump(
            tester,
            ShoppingProgressHeader(step: step, title: title),
            locale: locale,
            width: 360,
          );
          expect(
            tester.takeException(),
            isNull,
            reason: 'étape $step, ${title.name}',
          );
        }
      }
    });
  }
}
