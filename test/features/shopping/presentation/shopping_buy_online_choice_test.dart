import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart';
import 'package:dony/features/shopping/presentation/shopping_buy_online_choice.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ValueNotifier<bool> online;

  setUp(() => online = ValueNotifier(false));
  tearDown(() => online.dispose());

  Widget choice(
    ShoppingEligibility eligibility, {
    bool withNotifier = true,
    Locale locale = AppL10n.fr,
    double width = 360,
  }) => MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ShoppingBuyOnlineChoice(
              eligibility: eligibility,
              online: withNotifier ? online : null,
              departureCity: 'Paris',
              minDays: 2,
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> pump(WidgetTester tester, Widget w) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(w);
    await tester.pumpAndSettle();
  }

  final onlineCard = find.byKey(const Key('shopping-choice-online'));
  final haveCard = find.byKey(const Key('shopping-choice-have'));
  final reason = find.byKey(const Key('shopping-choice-reason'));

  const ineligible = {
    ShoppingIneligibleReason.notPlane:
        "Un achat en ligne ne voyage qu'en avion, et ce trajet n'est pas un vol.",
    ShoppingIneligibleReason.cardUnavailable:
        "Ce voyageur n'accepte que les espèces. Un achat en ligne se règle par "
        'carte ou par mobile money.',
    ShoppingIneligibleReason.tooLate:
        'Ce trajet part trop tôt pour un achat en ligne : le marchand doit '
        'livrer au moins 2 jours avant le départ.',
  };

  testWidgets('drapeau éteint : rien n\'est affiché', (tester) async {
    await pump(
      tester,
      choice(
        const ShoppingEligibility.ineligible(ShoppingIneligibleReason.flagOff),
        withNotifier: false,
      ),
    );
    expect(onlineCard, findsNothing);
    expect(haveCard, findsNothing);
    expect(find.text('Où en est votre colis ?'), findsNothing);
  });

  for (final entry in ineligible.entries) {
    testWidgets('${entry.key.name} : option grisée, phrase d\'explication, '
        'aucun geste', (tester) async {
      await pump(
        tester,
        choice(ShoppingEligibility.ineligible(entry.key), withNotifier: false),
      );

      expect(find.text("Je l'achète en ligne"), findsOneWidget);
      expect(tester.widget<Text>(reason).data, entry.value);
      // Grisée : sous une opacité réduite, annoncée inactive.
      final opacity = tester.widget<Opacity>(
        find.descendant(of: onlineCard, matching: find.byType(Opacity)),
      );
      expect(opacity.opacity, lessThan(1));
      expect(
        tester.getSemantics(onlineCard),
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
      );

      await tester.tap(onlineCard);
      await tester.pumpAndSettle();
      expect(online.value, isFalse);
      // Le parcours habituel reste choisi.
      expect(
        tester.getSemantics(haveCard),
        isSemantics(isButton: true, isSelected: true, hasSelectedState: true),
      );
      expect(find.byKey(const Key('shopping-choice-how')), findsNothing);
    });
  }

  testWidgets('trajet éligible : le choix bascule et explique la suite', (
    tester,
  ) async {
    await pump(tester, choice(const ShoppingEligibility.eligible()));

    expect(reason, findsNothing);
    expect(find.byKey(const Key('shopping-choice-how')), findsNothing);

    await tester.tap(onlineCard);
    await tester.pumpAndSettle();
    expect(online.value, isTrue);
    expect(
      find.text(
        'Le voyageur voit votre panier et accepte avant que vous payiez vos '
        'articles.',
      ),
      findsOneWidget,
    );
    expect(find.text("Son adresse s'affiche dès son accord."), findsOneWidget);
    expect(
      find.text('Vous payez ensuite le marchand vous-même, avec votre carte.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Le voyageur reçoit votre commande à son adresse, à Paris, puis '
        "l'emporte pour vous.",
      ),
      findsOneWidget,
    );

    await tester.tap(haveCard);
    await tester.pumpAndSettle();
    expect(online.value, isFalse);
    expect(find.byKey(const Key('shopping-choice-how')), findsNothing);
  });

  group('360 dp, sans débordement', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('${locale.languageCode} : éligible et choisi', (
        tester,
      ) async {
        online.value = true;
        await pump(
          tester,
          choice(const ShoppingEligibility.eligible(), locale: locale),
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('shopping-choice-how')), findsOneWidget);
      });

      for (final r in ineligible.keys) {
        testWidgets('${locale.languageCode} : ${r.name}', (tester) async {
          await pump(
            tester,
            choice(
              ShoppingEligibility.ineligible(r),
              withNotifier: false,
              locale: locale,
            ),
          );
          expect(tester.takeException(), isNull);
          expect(reason, findsOneWidget);
        });
      }
    }

    testWidgets('anglais : textes différents du français', (tester) async {
      await pump(
        tester,
        choice(
          const ShoppingEligibility.ineligible(
            ShoppingIneligibleReason.tooLate,
          ),
          withNotifier: false,
          locale: AppL10n.en,
        ),
      );
      expect(find.text("I'm buying it online"), findsOneWidget);
      expect(
        tester.widget<Text>(reason).data,
        'This trip leaves too soon for an online purchase: the store must '
        'deliver at least 2 days before departure.',
      );
    });
  });
}
