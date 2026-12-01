import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/handover_denied_notice_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/gate_harness.dart';

final _item = fakePending(
  kind: PendingConfirmationKind.handoverDeniedNotice,
  declaredAt: DateTime.utc(2026, 11, 28, 15, 40),
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(const PendingAnswerSubmitted(PendingAnswer.withdraw));
  });

  testWidgets('maquette 5', (tester) async {
    final bloc = mockPendingBloc();
    await pumpPendingScreen(
      tester,
      HandoverDeniedNoticeScreen(item: _item, submitting: false),
      bloc: bloc,
    );
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text(l.pendingDeniedNoticeBadge.toUpperCase()), findsOneWidget);
    expect(find.text(l.pendingDeniedNoticeTitle('Moussa')), findsOneWidget);
    expect(find.textContaining("l'avoir remis le 28 nov."), findsOneWidget);
    expect(find.text(l.pendingDeniedNoticeProofTitle), findsOneWidget);
    expect(find.text(l.pendingDeniedNoticeSafeTitle), findsOneWidget);
    await tester.tap(find.text(l.pendingDeniedNoticeOk));
    await tester.tap(find.text(l.pendingDeniedNoticeMistake));
    final answers = verify(
      () => bloc.add(captureAny()),
    ).captured.map((e) => (e as PendingAnswerSubmitted).answer);
    expect(answers, [PendingAnswer.acknowledge, PendingAnswer.withdraw]);
  });

  testWidgets('sans date de remise : texte sans moment', (tester) async {
    await pumpPendingScreen(
      tester,
      const HandoverDeniedNoticeScreen(
        item: PendingConfirmation(
          declarationId: 'd1',
          kind: PendingConfirmationKind.handoverDeniedNotice,
          bidId: 'b1',
          counterpartName: 'Moussa D.',
        ),
        submitting: false,
      ),
      bloc: mockPendingBloc(),
    );
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text(l.pendingDeniedNoticeBodyNoMoment), findsOneWidget);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('libellés sur une ligne à 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      await pumpPendingScreen(
        tester,
        HandoverDeniedNoticeScreen(item: _item, submitting: false),
        bloc: mockPendingBloc(),
        locale: locale,
      );
      expectLabelsFit(tester);
      if (locale == AppL10n.en) {
        expect(find.text("I haven't handed it over yet"), findsOneWidget);
      }
    });
  }
}
