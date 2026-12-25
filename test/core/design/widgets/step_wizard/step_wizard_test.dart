import 'package:dony/core/design/design_system.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../features/matching/presentation/widgets/trip_owner/trip_card_harness.dart'
    show loadAppFonts;
import '../../../../helpers/l10n_test_helpers.dart';

void main() {
  Widget app(Widget child, {Locale locale = AppL10n.fr}) => MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );

  Widget navBar({
    bool isFirst = false,
    bool showMissingHint = false,
    String? nextLabel,
    VoidCallback? onNext,
    VoidCallback? onPrevious,
    Locale locale = AppL10n.fr,
  }) => app(
    Scaffold(
      body: Center(
        child: SizedBox(
          width: 360,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: StepNavBar(
              isFirst: isFirst,
              onNext: onNext ?? () {},
              onPrevious: onPrevious,
              showMissingHint: showMissingHint,
              nextLabel: nextLabel,
            ),
          ),
        ),
      ),
    ),
    locale: locale,
  );

  group('StepProgressBar', () {
    testWidgets('progress bar announces step n of total', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(const Scaffold(body: StepProgressBar(step: 2, total: 6))),
      );

      expect(find.bySemanticsLabel('Étape 3 sur 6'), findsOneWidget);
      final track = tester.getSize(
        find.byKey(const Key('step-progress-track')),
      );
      final fill = tester.getSize(find.byKey(const Key('step-progress-fill')));
      expect(fill.width, closeTo(track.width * 0.5, 0.01));
      expect(track.height, 6);
      handle.dispose();
    });

    testWidgets('annonce en anglais « Step 3 of 6 »', (tester) async {
      enableEnglish();
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const Scaffold(body: StepProgressBar(step: 2, total: 6)),
          locale: AppL10n.en,
        ),
      );

      expect(find.bySemanticsLabel('Step 3 of 6'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('le remplissage s\'anime quand l\'étape change', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(const Scaffold(body: StepProgressBar(step: 0, total: 6))),
      );
      await tester.pumpWidget(
        app(const Scaffold(body: StepProgressBar(step: 5, total: 6))),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final mid = tester
          .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
          .widthFactor!;
      expect(mid, greaterThan(1 / 6));
      expect(mid, lessThan(1));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
            .widthFactor,
        1.0,
      );
    });
  });

  group('StepNavBar', () {
    testWidgets('nav bar first step shows only next', (tester) async {
      await tester.pumpWidget(navBar(isFirst: true));

      expect(find.text('Précédent'), findsNothing);
      expect(find.text('Suivant'), findsOneWidget);
      expect(find.byType(DonyButton), findsOneWidget);
      expect(tester.getSize(find.byType(DonyButton)).width, 320);
    });

    testWidgets('nav bar shows missing hint', (tester) async {
      await tester.pumpWidget(navBar(showMissingHint: true));

      expect(find.text('Complétez ce qui est en orange'), findsOneWidget);
    });

    testWidgets('sans showMissingHint, pas de ligne', (tester) async {
      await tester.pumpWidget(navBar());

      expect(find.text('Complétez ce qui est en orange'), findsNothing);
    });

    testWidgets('étapes suivantes : Précédent puis Suivant, callbacks', (
      tester,
    ) async {
      // Vraies polices : avec celle des tests, trop large, les boutons
      // passeraient sur deux lignes.
      await loadAppFonts();
      var next = 0;
      var previous = 0;
      await tester.pumpWidget(
        navBar(onNext: () => next++, onPrevious: () => previous++),
      );

      expect(find.text('Précédent'), findsOneWidget);
      final prevRect = tester.getRect(find.byType(DonyButton).at(0));
      final nextRect = tester.getRect(find.byType(DonyButton).at(1));
      expect(prevRect.right, lessThan(nextRect.left));
      expect(nextRect.width, greaterThan(prevRect.width));

      await tester.tap(find.text('Suivant'));
      await tester.tap(find.text('Précédent'));
      expect(next, 1);
      expect(previous, 1);
    });

    testWidgets('nextLabel remplace « Suivant »', (tester) async {
      await tester.pumpWidget(navBar(isFirst: true, nextLabel: 'Publier'));

      expect(find.text('Publier'), findsOneWidget);
      expect(find.text('Suivant'), findsNothing);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('next label fits one line at 360 dp in '
          '${locale.languageCode}', (tester) async {
        if (locale == AppL10n.en) enableEnglish();
        await loadAppFonts();
        final label = locale == AppL10n.fr
            ? 'Publier le trajet'
            : 'Publish trip';
        await tester.pumpWidget(
          navBar(nextLabel: label, showMissingHint: true, locale: locale),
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
          expect(
            tester.getSize(text).width,
            lessThanOrEqualTo(tester.getSize(fitted).width),
          );
          expect(tester.getSize(find.byWidget(button.widget)).height, 54);
        }
      });
    }
  });

  group('StepWizardScaffold', () {
    Widget scaffold({
      String? subtitle = 'Paris → Dakar',
      Widget? trailing,
      VoidCallback? onClose,
      VoidCallback? onBack,
    }) => app(
      StepWizardScaffold(
        title: 'Publier un trajet',
        subtitle: subtitle,
        step: 1,
        total: 6,
        onClose: onClose ?? () {},
        onBack: onBack ?? () {},
        trailing: trailing,
        body: const Text('contenu'),
        bottom: const Text('pied'),
      ),
    );

    testWidgets('affiche titre, sous-titre, barre, corps, pied', (
      tester,
    ) async {
      await tester.pumpWidget(scaffold());

      expect(find.text('Publier un trajet'), findsOneWidget);
      expect(find.text('Paris → Dakar'), findsOneWidget);
      expect(find.byType(StepProgressBar), findsOneWidget);
      expect(find.byType(DonyFeedbackButton), findsOneWidget);
      expect(find.text('contenu'), findsOneWidget);
      expect(find.text('pied'), findsOneWidget);
    });

    testWidgets('sans sous-titre, pas de seconde ligne', (tester) async {
      await tester.pumpWidget(scaffold(subtitle: null));

      expect(find.text('Paris → Dakar'), findsNothing);
      expect(find.text('Publier un trajet'), findsOneWidget);
    });

    testWidgets('trailing est placé dans l\'en-tête', (tester) async {
      await tester.pumpWidget(scaffold(trailing: const Text('Passer')));

      expect(find.text('Passer'), findsOneWidget);
      expect(
        tester.getRect(find.text('Passer')).bottom,
        lessThan(tester.getRect(find.byType(StepProgressBar)).top),
      );
    });

    testWidgets('la croix appelle onClose', (tester) async {
      var closed = 0;
      await tester.pumpWidget(scaffold(onClose: () => closed++));

      await tester.tap(find.byTooltip('Fermer'));
      expect(closed, 1);
    });

    testWidgets('le retour système appelle onBack', (tester) async {
      var back = 0;
      await tester.pumpWidget(scaffold(onBack: () => back++));

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(back, 1);
    });
  });
}
