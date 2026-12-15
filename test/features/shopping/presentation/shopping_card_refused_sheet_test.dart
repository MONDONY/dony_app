import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/shopping/presentation/shopping_card_refused_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';

final _content = find.byType(ShoppingCardRefusedContent);
final _ok = find.byKey(const Key('shopping-card-refused-ok'));
final _browser = find.byKey(const Key('shopping-card-refused-browser'));

void main() {
  setUpAll(loadAppFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 900),
    String? merchantName,
    VoidCallback? onOpenInBrowser,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => ShoppingCardRefusedSheet.show(
                  context,
                  merchantName: merchantName,
                  onOpenInBrowser: onOpenInBrowser,
                ),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await settle(tester);
  }

  testWidgets('conseils et rappel du remboursement du transport', (
    tester,
  ) async {
    await open(tester);

    expect(tester.takeException(), isNull);
    for (final text in [
      'Acheter avec Yadony',
      'Votre carte a été refusée par le marchand ?',
      'Essayez une autre carte.',
      'Activez les paiements en ligne et internationaux dans l\'appli de '
          'votre banque.',
      'Vérifiez le plafond de paiement de votre carte.',
      'Le transport déjà payé reste remboursable : annulez avant la '
          'réception du colis.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('en anglais', (tester) async {
    await open(tester, locale: AppL10n.en);
    expect(find.text('Buy with Yadony'), findsOneWidget);
    expect(find.text('Card declined by the merchant?'), findsOneWidget);
    expect(find.text('Try another card.'), findsOneWidget);
    expect(find.text('Got it'), findsOneWidget);
  });

  testWidgets('help starts with the nothing-to-pay, reminder and merchant '
      'cart sentences in FR and EN', (tester) async {
    final fr = {
      'Avant de payer, trouvez un voyageur',
      "Vous ne payez rien tant qu'un voyageur n'a pas accepté.",
      'Vous payez Zara directement, avec votre carte. Votre carte va chez le '
          'marchand, pas chez Yadony.',
      "Le panier du marchand reste à vous : il servira à payer après l'accord "
          'du voyageur.',
    };
    await open(tester, merchantName: 'Zara');
    final ys = <double>[];
    for (final text in fr) {
      expect(find.text(text), findsOneWidget, reason: text);
      ys.add(tester.getTopLeft(find.text(text)).dy);
    }
    expect(ys, [...ys]..sort());
    // Puis les conseils de la carte refusée, dans cet ordre.
    expect(
      tester
          .getTopLeft(find.text('Votre carte a été refusée par le marchand ?'))
          .dy,
      greaterThan(ys.last),
    );
  });

  testWidgets('help sentences in English', (tester) async {
    await open(tester, locale: AppL10n.en, merchantName: 'Zara');
    for (final text in [
      'Before you pay, find a traveler',
      'You pay nothing until a traveler has accepted.',
      'You pay Zara directly, with your card. Your card details go to the '
          'merchant, not to Yadony.',
      'The merchant\'s cart stays yours: it will be used to pay once the '
          'traveler has agreed.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('other site : the generic reminder', (tester) async {
    await open(tester);
    expect(
      find.text(
        'Vous payez ce marchand directement, avec votre carte. Votre carte va '
        'chez le marchand, pas chez Yadony.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Compris stays in stickyBottom', (tester) async {
    await open(tester, merchantName: 'Zara');
    expect(
      find.descendant(
        of: find.byKey(const Key('donyBottomSheetFooter')),
        matching: _ok,
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _content, matching: find.byType(DonyButton)),
      findsNothing,
    );
  });

  testWidgets('bouton dans le pied collant, jamais dans le contenu', (
    tester,
  ) async {
    await open(tester);
    expect(_ok, findsOneWidget);
    expect(
      find.descendant(of: _content, matching: find.byType(DonyButton)),
      findsNothing,
    );
  });

  testWidgets('feuille nommée pour les mesures et masquée du replay', (
    tester,
  ) async {
    await open(tester);
    final route = ModalRoute.of(tester.element(_content))!;
    expect(route.settings.name, '/sheet/shopping/card-refused');
    expect(
      find.ancestor(of: _content, matching: find.byType(DonyReplayMask)),
      findsOneWidget,
    );
  });

  testWidgets('« Compris » referme la feuille', (tester) async {
    await open(tester);
    tester.widget<DonyButton>(_ok).onPressed!();
    await settle(tester);
    expect(_content, findsNothing);
  });

  group('navigateur de secours', () {
    const note =
        "Votre panier ne suit pas dans le navigateur. L'adresse de livraison "
        'reste sur la fiche de votre colis.';

    testWidgets('absent : ni bouton, ni note', (tester) async {
      await open(tester);
      expect(_browser, findsNothing);
      expect(find.text(note), findsNothing);
    });

    testWidgets('présent : sous « Compris », dans le pied, avec la note dans '
        'le contenu', (tester) async {
      await open(tester, onOpenInBrowser: () {});

      expect(find.text('Ouvrir dans le navigateur'), findsOneWidget);
      expect(
        tester.widget<DonyButton>(_browser).variant,
        DonyButtonVariant.secondary,
      );
      final footer = find.byKey(const Key('donyBottomSheetFooter'));
      expect(find.descendant(of: footer, matching: _browser), findsOneWidget);
      expect(find.descendant(of: footer, matching: _ok), findsOneWidget);
      expect(
        tester.getTopLeft(_browser).dy,
        greaterThan(tester.getBottomLeft(_ok).dy),
      );
      expect(
        find.descendant(of: _content, matching: find.text(note)),
        findsOneWidget,
      );
    });

    testWidgets('touché : la feuille se ferme, une seule ouverture', (
      tester,
    ) async {
      var opened = 0;
      await open(tester, onOpenInBrowser: () => opened++);

      await tester.tap(_browser);
      await tester.tap(_browser, warnIfMissed: false);
      await settle(tester);

      expect(opened, 1);
      expect(_content, findsNothing);
      expect(find.text('ouvrir'), findsOneWidget);
    });
  });

  group('360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('${locale.languageCode} : sans débordement, bouton à sa '
          'taille', (tester) async {
        await open(
          tester,
          locale: locale,
          size: const Size(360, 640),
          merchantName: 'Zara',
          onOpenInBrowser: () {},
        );
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, find.byType(BottomSheet));
      });
    }
  });
}
