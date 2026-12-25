import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_wizard_scaffold.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../../helpers/l10n_test_helpers.dart';

void main() {
  Widget scaffold({
    VoidCallback? onClose,
    VoidCallback? onBack,
    Widget? body,
    Widget? bottom,
    Locale locale = AppL10n.fr,
  }) => MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: CreateBidWizardScaffold(
      step: CreateBidStep.parcel,
      routeLabel: 'Paris → Dakar',
      onClose: onClose ?? () {},
      onBack: onBack ?? () {},
      body: body ?? const Text('contenu'),
      bottom: bottom ?? const Text('pied'),
    ),
  );

  testWidgets('affiche titre, sous-titre, barre, corps et pied', (
    tester,
  ) async {
    await tester.pumpWidget(scaffold());

    expect(find.text('Faire une demande'), findsOneWidget);
    expect(find.text('Paris → Dakar'), findsOneWidget);
    expect(find.byType(StepProgressBar), findsOneWidget);
    expect(find.text('contenu'), findsOneWidget);
    expect(find.text('pied'), findsOneWidget);
  });

  testWidgets('la croix de 44 px s\'appelle « Fermer » et appelle onClose', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var closed = 0;
    await tester.pumpWidget(scaffold(onClose: () => closed++));

    final close = find.byTooltip('Fermer');
    expect(close, findsOneWidget);
    expect(find.bySemanticsLabel('Fermer'), findsWidgets);
    expect(tester.getSize(close).width, greaterThanOrEqualTo(44));
    expect(tester.getSize(close).height, greaterThanOrEqualTo(44));

    await tester.tap(close);
    expect(closed, 1);
    handle.dispose();
  });

  testWidgets('retour système : appelle onBack, ne ferme pas la route', (
    tester,
  ) async {
    var back = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CreateBidWizardScaffold(
                    step: CreateBidStep.weight,
                    routeLabel: 'Paris → Dakar',
                    onClose: () {},
                    onBack: () => back++,
                    body: const Text('contenu'),
                    bottom: const Text('pied'),
                  ),
                ),
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('contenu'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(back, 1);
    expect(find.text('contenu'), findsOneWidget);
  });

  testWidgets('le corps défile et ferme le clavier au défilement', (
    tester,
  ) async {
    await tester.pumpWidget(
      scaffold(body: const SizedBox(height: 3000, child: Text('contenu'))),
    );

    final scroll = tester.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView),
    );
    expect(
      scroll.keyboardDismissBehavior,
      ScrollViewKeyboardDismissBehavior.onDrag,
    );
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -300),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('le pied est une barre blanche bordée en haut, sous le corps', (
    tester,
  ) async {
    await tester.pumpWidget(scaffold());

    final bar = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byKey(const Key('step-wizard-bottom-bar')),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final deco = bar.decoration as BoxDecoration;
    expect(deco.color, AppTheme.light().colorScheme.surface);
    expect((deco.border! as Border).top.color, isNot(Colors.transparent));
    expect(deco.gradient, isNull);
    expect(
      tester.getRect(find.text('pied')).top,
      greaterThan(tester.getRect(find.text('contenu')).bottom),
    );
  });

  testWidgets('le pied reste au-dessus du clavier (dans body)', (tester) async {
    await tester.pumpWidget(scaffold());
    final bottomBefore = tester.getRect(find.text('pied')).bottom;

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();

    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final bottomAfter = tester.getRect(find.text('pied')).bottom;
    expect(
      bottomAfter,
      lessThanOrEqualTo(screenHeight - 300 / tester.view.devicePixelRatio),
    );
    expect(bottomAfter, lessThan(bottomBefore));
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
      isNull,
    );
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).resizeToAvoidBottomInset,
      isTrue,
    );
  });

  testWidgets('la croix s\'active par l\'action sémantique « tap »', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var closed = 0;
    await tester.pumpWidget(scaffold(onClose: () => closed++));

    final close = find.semantics.byLabel('Fermer');
    expect(close, findsOneWidget);
    expect(
      find.semantics.byAction(SemanticsAction.tap).evaluate().isNotEmpty,
      isTrue,
    );
    tester.semantics.tap(close);

    expect(closed, 1);
    handle.dispose();
  });

  double bottomGap(WidgetTester tester) =>
      tester.getRect(find.byKey(const Key('step-wizard-bottom-bar'))).bottom -
      tester.getRect(find.text('pied')).bottom;

  testWidgets(
    'sans clavier, 24 px au-dessus du bas, sans ajouter la zone sûre',
    (tester) async {
      final dpr = tester.view.devicePixelRatio;
      tester.view.viewPadding = FakeViewPadding(bottom: 34 * dpr);
      tester.view.padding = FakeViewPadding(bottom: 34 * dpr);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(scaffold());

      expect(bottomGap(tester), DonySpacing.xl);
    },
  );

  testWidgets('clavier ouvert : aucune marge basse en plus de la barre', (
    tester,
  ) async {
    final dpr = tester.view.devicePixelRatio;
    tester.view.viewPadding = FakeViewPadding(bottom: 34 * dpr);
    tester.view.viewInsets = FakeViewPadding(bottom: 300 * dpr);
    // Comme la plateforme : padding = viewPadding - viewInsets, plancher à 0.
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(scaffold());

    expect(bottomGap(tester), DonySpacing.md);
  });

  testWidgets('en anglais : titre « Make a request » et croix « Close »', (
    tester,
  ) async {
    enableEnglish();
    await tester.pumpWidget(scaffold(locale: AppL10n.en));

    expect(find.text('Make a request'), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);
  });
}
