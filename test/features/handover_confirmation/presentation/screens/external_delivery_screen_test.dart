import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_badge.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/external_delivery_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/gate_harness.dart';
import '../../helpers/pending_fakes.dart' show fakeExternalPending;

void main() {
  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(const PendingAnswerSubmitted(PendingAnswer.notYet));
  });

  Widget screen({
    bool submitting = false,
    PendingAnswer? busy,
    String? recipient = 'Fatou N.',
    bool listChanged = false,
  }) => ExternalDeliveryScreen(
    item: fakeExternalPending(recipientName: recipient),
    submitting: submitting,
    busyAnswer: busy,
    listChanged: listChanged,
  );

  testWidgets('textes de la maquette HY8', (tester) async {
    await pumpPendingScreen(tester, screen(), bloc: mockPendingBloc());
    expect(find.text('Avez-vous livré ce colis ?'), findsOneWidget);
    expect(find.byType(ExternalBadge), findsOneWidget);
    expect(find.text('Hors Yadony'), findsOneWidget);
    expect(find.text('Vêtements · 12 kg'), findsOneWidget);
    expect(find.text('Pour Fatou N.'), findsOneWidget);
    expect(find.text('Paris → Dakar, 28 nov.'), findsOneWidget);
    expect(find.text('DON-HY-4F2K9'), findsOneWidget);
    expect(find.text('Livré'), findsOneWidget);
    expect(find.text('Pas encore'), findsOneWidget);
    expect(find.text("Rendu à l'expéditeur"), findsOneWidget);
  });

  testWidgets('aucun montant ni paiement', (tester) async {
    await pumpPendingScreen(tester, screen(), bloc: mockPendingBloc());
    expect(find.textContaining('€'), findsNothing);
    expect(find.textContaining('paiement'), findsNothing);
    expect(find.textContaining('Paiement'), findsNothing);
    expect(find.textContaining('versement'), findsNothing);
  });

  testWidgets('sans destinataire, la ligne « Pour » est masquée', (
    tester,
  ) async {
    await pumpPendingScreen(
      tester,
      screen(recipient: null),
      bloc: mockPendingBloc(),
    );
    expect(find.textContaining('Pour '), findsNothing);
  });

  testWidgets('trois boutons empilés, le principal en haut', (tester) async {
    await pumpPendingScreen(tester, screen(), bloc: mockPendingBloc());
    final yes = tester.getRect(find.text('Livré'));
    final notYet = tester.getRect(find.text('Pas encore'));
    final returned = tester.getRect(find.text("Rendu à l'expéditeur"));
    expect(yes.top, lessThan(notYet.top));
    expect(notYet.top, lessThan(returned.top));
  });

  testWidgets('chaque bouton envoie sa réponse, sans identifiant', (
    tester,
  ) async {
    final bloc = mockPendingBloc();
    await pumpPendingScreen(tester, screen(), bloc: bloc);
    await tester.tap(find.text('Livré'));
    await tester.tap(find.text('Pas encore'));
    await tester.tap(find.text("Rendu à l'expéditeur"));
    final events = verify(() => bloc.add(captureAny())).captured;
    expect(events.map((e) => (e as PendingAnswerSubmitted).answer), [
      PendingAnswer.delivered,
      PendingAnswer.notYet,
      PendingAnswer.returned,
    ]);
    expect(
      events.every((e) => (e as PendingAnswerSubmitted).declarationId == null),
      isTrue,
    );
  });

  testWidgets('boutons désactivés et chargeur pendant l envoi', (tester) async {
    await pumpPendingScreen(
      tester,
      screen(submitting: true, busy: PendingAnswer.returned),
      bloc: mockPendingBloc(),
    );
    final buttons = tester
        .widgetList<DonyButton>(find.byType(DonyButton))
        .toList();
    expect(buttons, hasLength(3));
    expect(buttons.every((b) => b.onPressed == null), isTrue);
    expect(buttons.last.isLoading, isTrue);
    expect(buttons.first.isLoading, isFalse);
  });

  testWidgets('sortie Support seule : pas de conversation sans offre', (
    tester,
  ) async {
    final exits = RecordingPendingExits();
    await pumpPendingScreen(
      tester,
      screen(),
      bloc: mockPendingBloc(),
      exits: exits,
    );
    expect(find.text('Support'), findsOneWidget);
    expect(find.textContaining('Écrire'), findsNothing);
    await tester.tap(find.text('Support'));
    expect(exits.calls, ['support']);
  });

  testWidgets('liste changée : bandeau d information', (tester) async {
    await pumpPendingScreen(
      tester,
      screen(listChanged: true),
      bloc: mockPendingBloc(),
    );
    expect(
      find.text(lookupAppLocalizations(AppL10n.fr).pendingListUpdated),
      findsOneWidget,
    );
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('libellés sur une ligne à 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      await pumpPendingScreen(
        tester,
        ExternalDeliveryScreen(
          item: fakeExternalPending(recipientName: 'MAXIMILIENNE D.'),
          submitting: false,
          listChanged: true,
        ),
        bloc: mockPendingBloc(),
        locale: locale,
      );
      expectLabelsFit(tester);
      final l = lookupAppLocalizations(locale);
      expect(find.text(l.externalDeliveryTitle), findsOneWidget);
      expect(find.text(l.externalDeliveryReturned), findsOneWidget);
    });
  }
}
