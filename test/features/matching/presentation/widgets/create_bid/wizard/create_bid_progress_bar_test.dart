import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_progress_bar.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../../helpers/l10n_test_helpers.dart';

void main() {
  Widget wrap(CreateBidStep step, {Locale locale = AppL10n.fr}) => MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: CreateBidProgressBar(step: step)),
  );

  testWidgets('écran 2 : remplissage à 50 % et libellé « Étape 2 sur 4 »', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(wrap(CreateBidStep.parcel));

    final box = tester.widget<FractionallySizedBox>(
      find.byType(FractionallySizedBox),
    );
    expect(box.widthFactor, 0.5);
    expect(find.bySemanticsLabel('Étape 2 sur 4'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('piste de 6 px en neutral200, remplissage en couleur primaire', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(CreateBidStep.weight));

    final cs = AppTheme.light().colorScheme;
    final track = tester.widget<ColoredBox>(
      find.byKey(const Key('step-progress-track')),
    );
    expect(track.color, DonyColors.neutral200);
    expect(
      tester.getSize(find.byKey(const Key('step-progress-track'))).height,
      6,
    );
    final fill = tester.widget<ColoredBox>(
      find.byKey(const Key('step-progress-fill')),
    );
    expect(fill.color, cs.primary);
    expect(
      tester
          .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
          .widthFactor,
      0.25,
    );
  });

  testWidgets('chaque écran avance d\'un quart, le dernier remplit tout', (
    tester,
  ) async {
    for (final (step, factor) in [
      (CreateBidStep.weight, 0.25),
      (CreateBidStep.parcel, 0.5),
      (CreateBidStep.recipient, 0.75),
      (CreateBidStep.summary, 1.0),
    ]) {
      await tester.pumpWidget(wrap(step));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
            .widthFactor,
        factor,
        reason: '$step',
      );
    }
  });

  testWidgets('changer d\'écran anime le remplissage sur 350 ms', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(CreateBidStep.weight));
    await tester.pumpWidget(wrap(CreateBidStep.recipient));

    await tester.pump(const Duration(milliseconds: 100));
    final mid = tester
        .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
        .widthFactor!;
    expect(mid, greaterThan(0.25));
    expect(mid, lessThan(0.75));

    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester
          .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
          .widthFactor,
      0.75,
    );
  });

  testWidgets('libellé anglais « Step 3 of 4 »', (tester) async {
    enableEnglish();
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(wrap(CreateBidStep.recipient, locale: AppL10n.en));

    expect(find.bySemanticsLabel('Step 3 of 4'), findsOneWidget);
    handle.dispose();
  });
}
