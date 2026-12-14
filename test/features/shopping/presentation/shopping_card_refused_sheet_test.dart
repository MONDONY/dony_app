import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/shopping/presentation/shopping_card_refused_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';

final _content = find.byType(ShoppingCardRefusedContent);
final _ok = find.byKey(const Key('shopping-card-refused-ok'));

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
                onPressed: () => ShoppingCardRefusedSheet.show(context),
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
    expect(find.text('Card declined by the merchant?'), findsOneWidget);
    expect(find.text('Try another card.'), findsOneWidget);
    expect(find.text('Got it'), findsOneWidget);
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

  group('360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('${locale.languageCode} : sans débordement, bouton à sa '
          'taille', (tester) async {
        await open(tester, locale: locale, size: const Size(360, 640));
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, find.byType(BottomSheet));
      });
    }
  });
}
