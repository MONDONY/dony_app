import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/confirm_handover_list_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/confirm_handover_one_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/deny_handover_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/gate_harness.dart';

final _three = HandoverGroupScreen('a1', [
  fakePending(),
  fakePending(
    id: 'd2',
    counterpartName: 'Awa S.',
    parcelSummary: 'Épices · 2 kg',
  ),
  fakePending(
    id: 'd3',
    counterpartName: 'Ibrahima K.',
    parcelSummary: 'Livres · 2 kg',
  ),
]);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(const PendingStepRequested(PendingOverview()));
  });

  group('écran 2 : liste', () {
    testWidgets('trois colis dans l ordre, « J ai tout reçu » présent', (
      tester,
    ) async {
      await pumpPendingScreen(
        tester,
        ConfirmHandoverListScreen(screen: _three),
        bloc: mockPendingBloc(),
      );
      final l = lookupAppLocalizations(AppL10n.fr);
      expect(find.text(l.pendingConfirmHandoverTitle(3)), findsOneWidget);
      expect(
        find.text(l.pendingConfirmHandoverBadge(3).toUpperCase()),
        findsOneWidget,
      );
      final moussa = tester.getTopLeft(find.text('Moussa D.'));
      final awa = tester.getTopLeft(find.text('Awa S.'));
      final ibrahima = tester.getTopLeft(find.text('Ibrahima K.'));
      expect(moussa.dy, lessThan(awa.dy));
      expect(awa.dy, lessThan(ibrahima.dy));
      expect(find.text('Vêtements · 5 kg · donné le 28 nov.'), findsOneWidget);
      expect(find.text(l.pendingReceivedAll), findsOneWidget);
      expect(find.text(l.pendingExitMessages), findsOneWidget);
    });

    testWidgets(
      'un seul colis : titre au singulier, pas de « J ai tout reçu »',
      (tester) async {
        await pumpPendingScreen(
          tester,
          ConfirmHandoverListScreen(
            screen: HandoverGroupScreen('a1', [fakePending()]),
          ),
          bloc: mockPendingBloc(),
        );
        final l = lookupAppLocalizations(AppL10n.fr);
        expect(find.text(l.pendingConfirmHandoverTitle(1)), findsOneWidget);
        expect(find.text(l.pendingReceivedAll), findsNothing);
        expect(find.text('Écrire à Moussa'), findsOneWidget);
      },
    );

    testWidgets('« Pas reçu » et « Reçu » ajoutent la bonne étape', (
      tester,
    ) async {
      final bloc = mockPendingBloc();
      await pumpPendingScreen(
        tester,
        ConfirmHandoverListScreen(screen: _three),
        bloc: bloc,
      );
      final l = lookupAppLocalizations(AppL10n.fr);
      await tester.tap(find.text(l.pendingNotReceived).at(1));
      await tester.tap(find.text(l.pendingReceived).first);
      await tester.tap(find.text(l.pendingReceivedAll));
      final steps = verify(
        () => bloc.add(captureAny()),
      ).captured.map((e) => (e as PendingStepRequested).step).toList();
      expect(steps, const [
        PendingDenyOne('d2'),
        PendingConfirmOne('d1'),
        PendingCertifyAll(),
      ]);
    });
  });

  group('écran 3 : reçu', () {
    testWidgets('élision « colis d Awa »', (tester) async {
      await pumpPendingScreen(
        tester,
        ConfirmHandoverOneScreen(
          item: fakePending(counterpartName: 'Awa S.'),
          submitting: false,
        ),
        bloc: mockPendingBloc(),
      );
      expect(find.text("Avez-vous bien reçu le colis d'Awa ?"), findsOneWidget);
    });

    testWidgets('sans élision « colis de Moussa », réponse envoyée', (
      tester,
    ) async {
      final bloc = mockPendingBloc();
      await pumpPendingScreen(
        tester,
        ConfirmHandoverOneScreen(item: fakePending(), submitting: false),
        bloc: bloc,
      );
      expect(
        find.text('Avez-vous bien reçu le colis de Moussa ?'),
        findsOneWidget,
      );
      final l = lookupAppLocalizations(AppL10n.fr);
      await tester.tap(find.text(l.pendingConfirmOneYes));
      await tester.tap(find.text(l.commonBack));
      final events = verify(() => bloc.add(captureAny())).captured;
      final first = events.first as PendingAnswerSubmitted;
      expect(first.answer, PendingAnswer.received);
      expect(first.declarationId, 'd1');
      expect(
        (events.last as PendingStepRequested).step,
        const PendingOverview(),
      );
    });
  });

  group('écran 3b : pas reçu', () {
    testWidgets('tous les champs', (tester) async {
      final bloc = mockPendingBloc();
      await pumpPendingScreen(
        tester,
        DenyHandoverScreen(
          item: fakePending(
            weightKg: 5,
            contentCategory: 'Vêtements',
            counterpartAvatarUrl: 'https://img.test/a.jpg',
          ),
          submitting: false,
        ),
        bloc: bloc,
      );
      final l = lookupAppLocalizations(AppL10n.fr);
      expect(find.text(l.pendingDenyContent), findsOneWidget);
      expect(find.text(l.pendingDenyWeight), findsOneWidget);
      expect(find.text('5 kg'), findsOneWidget);
      expect(find.text(l.pendingDenyTrackingNumber), findsOneWidget);
      expect(find.text('YD-4F2K9'), findsOneWidget);
      expect(find.text(l.pendingDenyNotice('Moussa')), findsOneWidget);
      final avatar = tester.widget<DonyAvatar>(find.byType(DonyAvatar));
      expect(avatar.imageUrl, 'https://img.test/a.jpg');
      await tester.tap(find.text(l.pendingDenyYes));
      final event =
          verify(() => bloc.add(captureAny())).captured.single
              as PendingAnswerSubmitted;
      expect(event.answer, PendingAnswer.notReceived);
      final button = tester
          .widgetList<DonyButton>(find.byType(DonyButton))
          .first;
      expect(button.variant, DonyButtonVariant.destructive);
    });

    testWidgets('sans poids, contenu ni avatar : lignes masquées, initiales', (
      tester,
    ) async {
      await pumpPendingScreen(
        tester,
        DenyHandoverScreen(item: fakePending(), submitting: false),
        bloc: mockPendingBloc(),
      );
      final l = lookupAppLocalizations(AppL10n.fr);
      expect(find.text(l.pendingDenyContent), findsNothing);
      expect(find.text(l.pendingDenyWeight), findsNothing);
      expect(find.text('MD'), findsOneWidget);
    });
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('libellés sur une ligne à 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      for (final screen in <Widget>[
        ConfirmHandoverListScreen(screen: _three, listChanged: true),
        ConfirmHandoverOneScreen(
          item: fakePending(counterpartName: 'MAXIMILIENNE D.'),
          submitting: false,
        ),
        DenyHandoverScreen(
          item: fakePending(weightKg: 12.5, contentCategory: 'Vêtements'),
          submitting: false,
        ),
      ]) {
        await pumpPendingScreen(
          tester,
          screen,
          bloc: mockPendingBloc(),
          locale: locale,
        );
        expectLabelsFit(tester);
      }
    });
  }
}
