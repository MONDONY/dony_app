import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/delivery_denied_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/gate_harness.dart';

PendingConfirmation _item({
  String? recipient = 'Fatou N.',
  String? paymentMethod,
}) => fakePending(
  kind: PendingConfirmationKind.deliveryDenied,
  counterpartName: 'Awa S.',
  recipientName: recipient,
  declaredAt: DateTime.utc(2026, 11, 28, 15, 40),
  paymentMethod: paymentMethod,
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(const PendingAnswerSubmitted(PendingAnswer.contest));
  });

  testWidgets('maquette 8 avec destinataire, boutons empilés', (tester) async {
    final bloc = mockPendingBloc();
    await pumpPendingScreen(
      tester,
      DeliveryDeniedScreen(item: _item(), submitting: false),
      bloc: bloc,
    );
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text(l.pendingDeliveryDeniedTitle('Awa')), findsOneWidget);
    expect(
      find.textContaining("l'avoir livré à Fatou N. le 28 nov."),
      findsOneWidget,
    );
    expect(find.text(l.pendingDeliveryDeniedBlocked), findsOneWidget);
    expect(find.byType(DonyStatusBanner), findsOneWidget);
    final contest = tester.getRect(find.text(l.pendingDeliveryDeniedContest));
    final withdraw = tester.getRect(find.text(l.pendingDeliveryDeniedWithdraw));
    expect(contest.top, lessThan(withdraw.top));
    await tester.tap(find.text(l.pendingDeliveryDeniedContest));
    await tester.tap(find.text(l.pendingDeliveryDeniedWithdraw));
    final answers = verify(
      () => bloc.add(captureAny()),
    ).captured.map((e) => (e as PendingAnswerSubmitted).answer);
    expect(answers, [PendingAnswer.contest, PendingAnswer.withdraw]);
  });

  // D-4 : sans mode de paiement (back antérieur à #811), bandeau neutre, vrai
  // en carte, en mobile money et en espèces.
  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('bandeau neutre sur le paiement (${locale.languageCode})', (
      tester,
    ) async {
      await pumpPendingScreen(
        tester,
        DeliveryDeniedScreen(item: _item(), submitting: false),
        bloc: mockPendingBloc(),
        locale: locale,
      );
      final l = lookupAppLocalizations(locale);
      expect(find.text(l.pendingDeliveryDeniedBlocked), findsOneWidget);
      expect(
        l.pendingDeliveryDeniedBlocked,
        isNot(matches(RegExp('paiement|payment|paid', caseSensitive: false))),
      );
    });
  }

  // yadony-back #811 : le bandeau suit le mode de paiement du colis.
  for (final locale in [AppL10n.fr, AppL10n.en]) {
    final code = locale.languageCode;
    final l = lookupAppLocalizations(locale);

    for (final method in ['STRIPE', 'MOBILE_MONEY']) {
      testWidgets('$method : paiement bloqué annoncé ($code)', (tester) async {
        await pumpPendingScreen(
          tester,
          DeliveryDeniedScreen(
            item: _item(paymentMethod: method),
            submitting: false,
          ),
          bloc: mockPendingBloc(),
          locale: locale,
        );
        expect(find.text(l.pendingDeliveryDeniedBlockedPaid), findsOneWidget);
        expect(find.text(l.pendingDeliveryDeniedBlocked), findsNothing);
        expect(
          l.pendingDeliveryDeniedBlockedPaid,
          matches(RegExp('paiement|payment', caseSensitive: false)),
        );
        expectLabelsFit(tester);
      });
    }

    testWidgets('CASH : aucun paiement bloqué annoncé ($code)', (tester) async {
      await pumpPendingScreen(
        tester,
        DeliveryDeniedScreen(
          item: _item(paymentMethod: 'CASH'),
          submitting: false,
        ),
        bloc: mockPendingBloc(),
        locale: locale,
      );
      final text = l.pendingDeliveryDeniedBlockedCash;
      expect(find.text(text), findsOneWidget);
      expect(
        text,
        isNot(
          matches(
            RegExp(
              'paiement|bloqué|versé|payment|on hold',
              caseSensitive: false,
            ),
          ),
        ),
      );
      expect(text, matches(RegExp('espèces|cash', caseSensitive: false)));
      expectLabelsFit(tester);
    });

    testWidgets('mode ancien ou inconnu : bandeau neutre ($code)', (
      tester,
    ) async {
      await pumpPendingScreen(
        tester,
        DeliveryDeniedScreen(
          item: _item(paymentMethod: 'ORANGE_MONEY'),
          submitting: false,
        ),
        bloc: mockPendingBloc(),
        locale: locale,
      );
      expect(find.text(l.pendingDeliveryDeniedBlocked), findsOneWidget);
    });
  }

  testWidgets('sans destinataire : repli', (tester) async {
    await pumpPendingScreen(
      tester,
      DeliveryDeniedScreen(item: _item(recipient: null), submitting: false),
      bloc: mockPendingBloc(),
    );
    expect(
      find.textContaining("Vous avez déclaré l'avoir livré le 28 nov."),
      findsOneWidget,
    );
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('libellés sur une ligne à 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      await pumpPendingScreen(
        tester,
        DeliveryDeniedScreen(item: _item(), submitting: false),
        bloc: mockPendingBloc(),
        locale: locale,
      );
      expectLabelsFit(tester);
    });
  }
}
