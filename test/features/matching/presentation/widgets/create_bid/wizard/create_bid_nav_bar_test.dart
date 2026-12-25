import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_nav_bar.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../../helpers/l10n_test_helpers.dart';
import '../../trip_owner/trip_card_harness.dart' show loadAppFonts;

void main() {
  Widget wrap(
    CreateBidStep step, {
    VoidCallback? onNext,
    VoidCallback? onPrevious,
    bool showMissingHint = false,
    Locale locale = AppL10n.fr,
  }) => MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 360,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: CreateBidNavBar(
              step: step,
              onNext: onNext ?? () {},
              onPrevious: onPrevious ?? () {},
              showMissingHint: showMissingHint,
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('écran 1 : un seul bouton « Suivant » en pleine largeur', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(CreateBidStep.weight));

    expect(find.byType(DonyButton), findsOneWidget);
    expect(find.text('Suivant'), findsOneWidget);
    expect(find.text('Précédent'), findsNothing);
    expect(tester.getSize(find.byType(DonyButton)).width, 320);
    expect(tester.getSize(find.byType(DonyButton)).height, 54);
  });

  for (final step in [CreateBidStep.parcel, CreateBidStep.recipient]) {
    testWidgets('$step : « Précédent » (contour) puis « Suivant » (plein)', (
      tester,
    ) async {
      await loadAppFonts();
      await tester.pumpWidget(wrap(step));

      final buttons = tester
          .widgetList<DonyButton>(find.byType(DonyButton))
          .toList();
      expect(buttons.map((b) => b.label), ['Précédent', 'Suivant']);
      expect(buttons[0].variant, DonyButtonVariant.secondary);
      expect(buttons[1].variant, DonyButtonVariant.primary);
      // Précédent à gauche, Suivant plus large à droite.
      final previous = tester.getRect(find.byType(DonyButton).at(0));
      final next = tester.getRect(find.byType(DonyButton).at(1));
      expect(previous.right, lessThan(next.left));
      expect(next.width, greaterThan(previous.width));
      expect(previous.height, 54);
      expect(next.height, 54);
    });
  }

  testWidgets('les boutons appellent onNext et onPrevious', (tester) async {
    var next = 0;
    var previous = 0;
    await tester.pumpWidget(
      wrap(
        CreateBidStep.parcel,
        onNext: () => next++,
        onPrevious: () => previous++,
      ),
    );

    await tester.tap(find.text('Suivant'));
    await tester.tap(find.text('Précédent'));

    expect(next, 1);
    expect(previous, 1);
  });

  testWidgets('écran 1 : « Suivant » appelle onNext', (tester) async {
    var next = 0;
    await tester.pumpWidget(wrap(CreateBidStep.weight, onNext: () => next++));

    await tester.tap(find.text('Suivant'));

    expect(next, 1);
  });

  testWidgets('showMissingHint affiche la ligne orange au-dessus des boutons', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(CreateBidStep.parcel, showMissingHint: true));

    const hint = 'Complétez ce qui est en orange';
    expect(find.text(hint), findsOneWidget);
    final style = tester.widget<Text>(find.text(hint)).style!;
    expect(style.color, DonyColors.terra700);
    expect(style.fontSize, 13);
    expect(style.fontWeight, FontWeight.w700);
    expect(
      tester.getRect(find.text(hint)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(DonyButton).first).top),
    );
  });

  testWidgets('sans showMissingHint, pas de ligne', (tester) async {
    await tester.pumpWidget(wrap(CreateBidStep.parcel));

    expect(find.text('Complétez ce qui est en orange'), findsNothing);
  });

  testWidgets('écran 4 : aucune barre (le récapitulatif a la sienne)', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(CreateBidStep.summary, showMissingHint: true));

    expect(find.byType(DonyButton), findsNothing);
    expect(find.text('Complétez ce qui est en orange'), findsNothing);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 dp, ${locale.languageCode} : libellés sur une ligne, sans '
        'réduction', (tester) async {
      if (locale == AppL10n.en) enableEnglish();
      // Vraies polices : celle de repli des tests (Ahem) fait 1 em par
      // lettre et fausserait la mesure.
      await loadAppFonts();
      await tester.pumpWidget(
        wrap(CreateBidStep.recipient, locale: locale, showMissingHint: true),
      );

      expect(tester.takeException(), isNull);
      for (final button in find.byType(DonyButton).evaluate()) {
        final fitted = find.descendant(
          of: find.byWidget(button.widget),
          matching: find.byType(FittedBox),
        );
        final text = find.descendant(
          of: find.byWidget(button.widget),
          matching: find.byType(Text),
        );
        // FittedBox(scaleDown) ne réduit le texte que s'il est plus large
        // que lui : le texte doit tenir dans la largeur disponible.
        expect(
          tester.getSize(text).width,
          lessThanOrEqualTo(tester.getSize(fitted).width),
        );
        expect(tester.getSize(find.byWidget(button.widget)).height, 54);
      }
    });
  }

  testWidgets('en anglais : Next / Previous / Fill in what is in orange', (
    tester,
  ) async {
    enableEnglish();
    await tester.pumpWidget(
      wrap(CreateBidStep.parcel, locale: AppL10n.en, showMissingHint: true),
    );

    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Previous'), findsOneWidget);
    expect(find.text('Fill in what is in orange'), findsOneWidget);
  });
}
