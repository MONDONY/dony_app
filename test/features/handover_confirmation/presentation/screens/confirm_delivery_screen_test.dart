import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/confirm_delivery_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/gate_harness.dart';

PendingConfirmation _item({
  String? photo,
  String? recipient = 'Fatou N.',
  String? place = 'Aéroport de Dakar',
  Duration? left = const Duration(hours: 47, minutes: 20),
}) => fakePending(
  kind: PendingConfirmationKind.confirmDelivery,
  declaredAt: DateTime.utc(2026, 11, 28, 15, 40),
  autoConfirmAt: left == null ? null : kPendingNow.add(left),
  declarationPhotoUrl: photo,
  recipientName: recipient,
  deliveryPlace: place,
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(const PendingAnswerSubmitted(PendingAnswer.received));
  });

  Future<void> pump(
    WidgetTester tester,
    PendingConfirmation item, {
    Locale locale = AppL10n.fr,
    MockPendingConfirmationBloc? bloc,
  }) => pumpPendingScreen(
    tester,
    ConfirmDeliveryScreen(item: item, now: kPendingNow, submitting: false),
    bloc: bloc ?? mockPendingBloc(),
    locale: locale,
  );

  testWidgets('maquette 7 avec photo, compteur « 47 h »', (tester) async {
    await pump(tester, _item(photo: 'https://img.test/livraison.jpg'));
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text(l.pendingConfirmDeliveryTitle('Moussa')), findsOneWidget);
    expect(find.text(l.pendingConfirmDeliveryAsk('Fatou N.')), findsOneWidget);
    expect(find.textContaining('Livré le 28 nov.'), findsOneWidget);
    expect(
      find.text(l.pendingConfirmDeliveryAuto(47, 'Moussa')),
      findsOneWidget,
    );
    expect(find.textContaining('dans 47 h'), findsOneWidget);
  });

  // D-4 : la liste ne dit pas le mode de paiement, et en espèces le voyageur
  // est payé en main propre. Le compteur ne parle donc pas d'argent.
  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('compteur neutre sur le paiement (${locale.languageCode})', (
      tester,
    ) async {
      await pump(tester, _item(), locale: locale);
      final l = lookupAppLocalizations(locale);
      final auto = l.pendingConfirmDeliveryAuto(47, 'Moussa');
      expect(find.text(auto), findsOneWidget);
      expect(auto, contains('Moussa'));
      expect(
        auto,
        isNot(
          matches(RegExp('paiement|versé|paid|payment', caseSensitive: false)),
        ),
      );
    });
  }

  testWidgets('catégorie du colis traduite en anglais (D-5)', (tester) async {
    await pump(
      tester,
      fakePending(
        kind: PendingConfirmationKind.confirmDelivery,
        parcelSummary: 'Vêtements & tissus, Chaussures · 2.5 kg',
      ),
      locale: AppL10n.en,
    );
    expect(find.text('Clothing & fabrics, Shoes · 2.5 kg'), findsOneWidget);
    expect(find.textContaining('Vêtements'), findsNothing);
  });

  testWidgets('photo en erreur masquée, le lieu reste', (tester) async {
    await pump(tester, _item(photo: 'https://img.test/livraison.jpg'));
    await tester.pumpAndSettle();
    expect(find.byType(AspectRatio), findsNothing);
    expect(find.text('Aéroport de Dakar'), findsOneWidget);
  });

  testWidgets('sans photo : ligne du lieu seule', (tester) async {
    await pump(tester, _item());
    expect(find.byKey(const ValueKey('delivery-photo')), findsNothing);
    expect(find.text('Aéroport de Dakar'), findsOneWidget);
  });

  testWidgets('sans lieu ni destinataire : lignes masquées, repli', (
    tester,
  ) async {
    await pump(tester, _item(recipient: null, place: null));
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text(l.pendingConfirmDeliveryAskFallback), findsOneWidget);
    expect(find.text('Aéroport de Dakar'), findsNothing);
  });

  testWidgets('« moins d une heure »', (tester) async {
    await pump(tester, _item(left: const Duration(minutes: 20)));
    expect(find.textContaining("moins d'une heure"), findsOneWidget);
  });

  testWidgets('compteur absent sans autoConfirmAt', (tester) async {
    await pump(tester, _item(left: null));
    expect(find.textContaining('automatiquement'), findsNothing);
  });

  testWidgets('« Pas reçu » et « Reçu » côte à côte, réponses envoyées', (
    tester,
  ) async {
    final bloc = mockPendingBloc();
    await pump(tester, _item(), bloc: bloc);
    final l = lookupAppLocalizations(AppL10n.fr);
    final notReceived = tester.getRect(find.text(l.pendingNotReceived));
    final received = tester.getRect(find.text(l.pendingReceived));
    expect(notReceived.center.dy, received.center.dy);
    expect(notReceived.left, lessThan(received.left));
    await tester.tap(find.text(l.pendingNotReceived));
    await tester.tap(find.text(l.pendingReceived));
    final answers = verify(
      () => bloc.add(captureAny()),
    ).captured.map((e) => (e as PendingAnswerSubmitted).answer);
    expect(answers, [PendingAnswer.notReceived, PendingAnswer.received]);
    expect(find.byType(DonyButton), findsNWidgets(2));
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('libellés sur une ligne à 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      await pump(tester, _item(), locale: locale);
      expectLabelsFit(tester);
    });
  }
}
