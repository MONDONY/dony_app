import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/ask_handover_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/gate_harness.dart';

final _item = fakePending(
  kind: PendingConfirmationKind.askSenderHandover,
  bidId: 'b1',
  handoverDeadline: DateTime.utc(2026, 11, 29, 10),
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(const PendingAnswerSubmitted(PendingAnswer.notYet));
  });

  testWidgets('textes de la maquette avec date limite', (tester) async {
    await pumpPendingScreen(
      tester,
      AskHandoverScreen(item: _item, submitting: false, listChanged: false),
      bloc: mockPendingBloc(),
    );
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text(l.pendingAskHandoverTitle('Moussa')), findsOneWidget);
    expect(
      find.textContaining('Date limite de dépôt : 29 nov.'),
      findsOneWidget,
    );
    expect(find.text(l.pendingAskHandoverBody('Moussa')), findsOneWidget);
    expect(find.text('YD-4F2K9'), findsOneWidget);
    expect(find.text(l.todoTileBadgeReplyNeeded.toUpperCase()), findsOneWidget);
  });

  testWidgets('sans date limite, la ligne est masquée', (tester) async {
    await pumpPendingScreen(
      tester,
      AskHandoverScreen(
        item: fakePending(kind: PendingConfirmationKind.askSenderHandover),
        submitting: false,
        listChanged: false,
      ),
      bloc: mockPendingBloc(),
    );
    expect(find.textContaining('Date limite'), findsNothing);
  });

  testWidgets('boutons empilés, le principal en haut, réponses envoyées', (
    tester,
  ) async {
    final bloc = mockPendingBloc();
    await pumpPendingScreen(
      tester,
      AskHandoverScreen(item: _item, submitting: false, listChanged: false),
      bloc: bloc,
    );
    final l = lookupAppLocalizations(AppL10n.fr);
    final yes = tester.getRect(find.text(l.pendingAskHandoverYes));
    final notYet = tester.getRect(find.text(l.pendingAskHandoverNotYet));
    expect(yes.top, lessThan(notYet.top));
    await tester.tap(find.text(l.pendingAskHandoverYes));
    await tester.tap(find.text(l.pendingAskHandoverNotYet));
    final events = verify(() => bloc.add(captureAny())).captured;
    expect(events.map((e) => (e as PendingAnswerSubmitted).answer), [
      PendingAnswer.handedOver,
      PendingAnswer.notYet,
    ]);
    expect((events.first as PendingAnswerSubmitted).declarationId, 'd1');
  });

  testWidgets('bouton désactivé et chargeur pendant l envoi', (tester) async {
    final bloc = mockPendingBloc();
    await pumpPendingScreen(
      tester,
      AskHandoverScreen(
        item: _item,
        submitting: true,
        busyAnswer: PendingAnswer.handedOver,
        listChanged: false,
      ),
      bloc: bloc,
    );
    final buttons = tester
        .widgetList<DonyButton>(find.byType(DonyButton))
        .toList();
    expect(buttons.first.isLoading, isTrue);
    expect(buttons.last.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('sorties « Écrire à Moussa » et « Support »', (tester) async {
    final exits = RecordingPendingExits();
    await pumpPendingScreen(
      tester,
      AskHandoverScreen(item: _item, submitting: false, listChanged: false),
      bloc: mockPendingBloc(),
      exits: exits,
    );
    await tester.tap(find.text('Écrire à Moussa'));
    await tester.tap(find.text('Support'));
    expect(exits.calls, ['write:b1', 'support']);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('libellés sur une ligne à 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      await pumpPendingScreen(
        tester,
        AskHandoverScreen(
          item: fakePending(
            kind: PendingConfirmationKind.askSenderHandover,
            counterpartName: 'MAXIMILIENNE D.',
            handoverDeadline: DateTime.utc(2026, 11, 29, 10),
          ),
          submitting: false,
          listChanged: true,
        ),
        bloc: mockPendingBloc(),
        locale: locale,
      );
      expectLabelsFit(tester);
    });
  }
}
