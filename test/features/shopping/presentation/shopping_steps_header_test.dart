import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/domain/shopping_journey_step.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/features/shopping/presentation/shopping_steps_header.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = AppL10n.fr,
    double width = 400,
    double textScale = 1,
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
        builder: (context, app) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: app!,
        ),
        home: Scaffold(body: Column(children: [child])),
      ),
    );
    await tester.pump();
  }

  Color? barColor(WidgetTester tester, int i) =>
      (tester
                  .widget<Container>(find.byKey(Key('shopping-step-bar-$i')))
                  .decoration!
              as BoxDecoration)
          .color;

  final checks = find.byWidgetPredicate(
    (w) => w is DonyIcon && w.name == 'check',
  );

  testWidgets('Réserver en cours : deux barres pleines, une étape cochée', (
    tester,
  ) async {
    await pump(
      tester,
      const ShoppingStepsHeader(step: ShoppingJourneyStep.reserve),
    );

    expect(find.text('Choisir'), findsOneWidget);
    expect(find.text('2. Réserver'), findsOneWidget);
    expect(find.text('3. Commander'), findsOneWidget);
    final primary = AppTheme.light().colorScheme.primary;
    expect(barColor(tester, 0), primary);
    expect(barColor(tester, 1), primary);
    expect(barColor(tester, 2), isNot(primary));
    expect(checks, findsOneWidget);
  });

  testWidgets('étape en cours en gras, les autres non', (tester) async {
    await pump(
      tester,
      const ShoppingStepsHeader(step: ShoppingJourneyStep.choose),
    );

    FontWeight? weight(String text) =>
        tester.widget<Text>(find.text(text)).style?.fontWeight;
    expect(weight('1. Choisir'), FontWeight.w800);
    expect(weight('2. Réserver'), isNot(FontWeight.w800));
  });

  testWidgets('tout est fait : trois barres pleines, trois coches', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      const ShoppingStepsHeader(step: ShoppingJourneyStep.order, done: true),
    );

    final primary = AppTheme.light().colorScheme.primary;
    for (var i = 0; i < 3; i++) {
      expect(barColor(tester, i), primary, reason: 'barre $i');
    }
    expect(checks, findsNWidgets(3));
    expect(find.bySemanticsLabel('Les 3 étapes sont faites'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('lecteur d’écran : l’étape, une seule fois', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      const ShoppingStepsHeader(step: ShoppingJourneyStep.reserve),
    );

    expect(find.bySemanticsLabel('Étape 2 sur 3 : Réserver'), findsOneWidget);
    expect(find.bySemanticsLabel('3. Commander'), findsNothing);
    handle.dispose();
  });

  testWidgets('titre de l’état sous les étapes, un texte par état', (
    tester,
  ) async {
    const texts = {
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
    expect(texts.keys, unorderedEquals(ShoppingSenderTitle.values));
    for (final MapEntry(key: title, value: text) in texts.entries) {
      await pump(
        tester,
        ShoppingStepsHeader(step: ShoppingJourneyStep.order, title: title),
      );
      expect(find.text(text), findsOneWidget, reason: '$title');
    }
  });

  testWidgets('anglais : Choose, Book, Order', (tester) async {
    await pump(
      tester,
      const ShoppingStepsHeader(step: ShoppingJourneyStep.choose),
      locale: AppL10n.en,
    );

    expect(find.text('1. Choose'), findsOneWidget);
    expect(find.text('2. Book'), findsOneWidget);
    expect(find.text('3. Order'), findsOneWidget);
  });

  testWidgets('360 dp, FR et EN, jusqu’à 200 % : aucun libellé coupé', (
    tester,
  ) async {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        for (final done in [false, true]) {
          await pump(
            tester,
            ShoppingStepsBar(step: ShoppingJourneyStep.order, done: done),
            locale: locale,
            width: 360,
            textScale: scale,
          );
          final reason = '$locale, texte à $scale, fait : $done';
          expect(tester.takeException(), isNull, reason: reason);
          for (final text in find.byType(RichText).evaluate()) {
            final paragraph = text.renderObject! as RenderParagraph;
            expect(paragraph.didExceedMaxLines, isFalse, reason: reason);
          }
        }
      }
    }
  });
}
