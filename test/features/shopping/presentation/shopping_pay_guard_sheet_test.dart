import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/presentation/shopping_pay_guard_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Ouvre la feuille ; la réponse arrive dans la liste rendue.
  Future<List<ShoppingPayGuardChoice?>> open(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 900),
    bool hasItems = true,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final answers = <ShoppingPayGuardChoice?>[];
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
                onPressed: () async => answers.add(
                  await ShoppingPayGuardSheet.show(context, hasItems: hasItems),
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
    return answers;
  }

  final find1 = find.byKey(const Key('shopping-pay-guard-main'));
  final payAnyway = find.byKey(const Key('shopping-pay-guard-pay'));

  testWidgets('dit pourquoi attendre, et les trois étapes', (tester) async {
    await open(tester);
    for (final text in [
      'Attendez avant de payer',
      'Vous n\'avez pas encore l\'adresse d\'un voyageur. Sans elle, votre '
          'commande n\'arrivera pas.',
      'Réservez un voyageur, sans rien payer.',
      'Il accepte et vous donne son adresse.',
      'Vous revenez payer ici.',
      'Trouver un voyageur',
      'Payer sans Yadony',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('chaque bouton rend son choix', (tester) async {
    var answers = await open(tester);
    await tester.tap(find1);
    await settle(tester);
    expect(answers, [ShoppingPayGuardChoice.findTraveler]);

    answers = await open(tester, hasItems: false);
    expect(find.text('Faire ma liste'), findsOneWidget);
    expect(find.text('Trouver un voyageur'), findsNothing);
    await tester.tap(find1);
    await settle(tester);
    expect(answers, [ShoppingPayGuardChoice.makeList]);

    answers = await open(tester);
    await tester.tap(payAnyway);
    await settle(tester);
    expect(answers, [ShoppingPayGuardChoice.payAnyway]);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 × 640 ${locale.languageCode} : libellés sur une ligne, '
        'aucun débordement', (tester) async {
      for (final hasItems in [true, false]) {
        await open(
          tester,
          locale: locale,
          size: const Size(360, 640),
          hasItems: hasItems,
        );
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, find.byType(BottomSheet));
        await tester.tap(payAnyway);
        await settle(tester);
      }
    });
  }
}
