import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/ask_delivery_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/gate_harness.dart';

final _full = fakePending(
  kind: PendingConfirmationKind.askTravelerDelivery,
  counterpartName: 'Awa S.',
  arrivalCity: 'Dakar',
  arrivalDate: DateTime(2026, 12, 3),
  recipientName: 'Fatou N.',
  deliveryPlace: 'Aéroport de Dakar',
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(const PendingDeliveryPhotoRemoved());
  });

  testWidgets('textes de la maquette 6', (tester) async {
    await pumpPendingScreen(
      tester,
      AskDeliveryScreen(item: _full, submitting: false),
      bloc: mockPendingBloc(),
    );
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text("Avez-vous livré le colis d'Awa ?"), findsOneWidget);
    expect(
      find.text('Votre trajet est arrivé à Dakar le 3 décembre.'),
      findsOneWidget,
    );
    expect(find.text(l.pendingAskDeliveryNoCode), findsOneWidget);
    expect(find.text('Pour Fatou N.'), findsOneWidget);
    expect(find.text('Aéroport de Dakar'), findsOneWidget);
    expect(find.text(l.pendingDeliveryPhotoTitle), findsOneWidget);
  });

  testWidgets('champs absents : lignes masquées', (tester) async {
    await pumpPendingScreen(
      tester,
      AskDeliveryScreen(
        item: fakePending(kind: PendingConfirmationKind.askTravelerDelivery),
        submitting: false,
      ),
      bloc: mockPendingBloc(),
    );
    expect(find.text('Avez-vous livré le colis de Moussa ?'), findsOneWidget);
    expect(find.textContaining('Votre trajet est arrivé'), findsNothing);
    expect(find.textContaining('Pour '), findsNothing);
  });

  testWidgets('photo prise puis retirée', (tester) async {
    final bloc = mockPendingBloc();
    await pumpPendingScreen(
      tester,
      AskDeliveryScreen(item: _full, submitting: false),
      bloc: bloc,
    );
    final l = lookupAppLocalizations(AppL10n.fr);
    await tester.tap(find.text(l.parcelRefusalTakePhoto));
    expect(
      verify(() => bloc.add(captureAny())).captured.single,
      isA<PendingPhotoRequested>(),
    );
    await pumpPendingScreen(
      tester,
      AskDeliveryScreen(
        item: _full,
        photoPath: '/tmp/absent.jpg',
        submitting: false,
      ),
      bloc: bloc,
    );
    await tester.ensureVisible(find.byTooltip(l.parcelRefusalRemovePhoto));
    await tester.tap(find.byTooltip(l.parcelRefusalRemovePhoto));
    expect(
      verify(() => bloc.add(captureAny())).captured.single,
      isA<PendingDeliveryPhotoRemoved>(),
    );
  });

  testWidgets('photo en échec : « Envoyer sans photo »', (tester) async {
    final bloc = mockPendingBloc();
    await pumpPendingScreen(
      tester,
      AskDeliveryScreen(
        item: _full,
        photoPath: '/tmp/absent.jpg',
        submitting: false,
        error: const StorageException('x', code: kDeliveryPhotoFailedCode),
      ),
      bloc: bloc,
    );
    final l = lookupAppLocalizations(AppL10n.fr);
    expect(find.text(l.errorDeliveryPhotoFailedTitle), findsOneWidget);
    await tester.ensureVisible(find.text(l.pendingSendWithoutPhoto));
    await tester.tap(find.text(l.pendingSendWithoutPhoto));
    final events = verify(() => bloc.add(captureAny())).captured;
    expect(events.first, isA<PendingDeliveryPhotoRemoved>());
    expect(
      (events.last as PendingAnswerSubmitted).answer,
      PendingAnswer.delivered,
    );
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('libellés sur une ligne à 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      await pumpPendingScreen(
        tester,
        AskDeliveryScreen(
          item: _full,
          photoPath: '/tmp/absent.jpg',
          submitting: false,
          error: const StorageException('x', code: kDeliveryPhotoFailedCode),
        ),
        bloc: mockPendingBloc(),
        locale: locale,
      );
      expectLabelsFit(tester);
    });
  }
}
