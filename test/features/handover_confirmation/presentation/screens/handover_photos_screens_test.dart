import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/certify_all_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/screens/handover_photos_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/photo_slot.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/gate_harness.dart';

HandoverGroupScreen _group({bool weights = true}) => HandoverGroupScreen('a1', [
  fakePending(weightKg: weights ? 5 : null),
  fakePending(
    id: 'd2',
    counterpartName: 'Awa S.',
    weightKg: weights ? 2 : null,
  ),
  fakePending(id: 'd3', counterpartName: 'Ibrahima K.', weightKg: 2),
]);

PhotoTarget _target(
  String id,
  String name, [
  PhotoSlotStatus status = PhotoSlotStatus.empty,
]) => PhotoTarget(
  declarationId: id,
  bidId: 'b-$id',
  counterpartName: name,
  parcelSummary: 'Vêtements · 5 kg',
  status: status,
  localPath: status == PhotoSlotStatus.empty ? null : '/tmp/absent.jpg',
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(const PendingPhotosFinished());
  });

  group('écran 2a', () {
    testWidgets('total « 3 colis · 9 kg »', (tester) async {
      final bloc = mockPendingBloc();
      await pumpPendingScreen(
        tester,
        CertifyAllScreen(screen: _group(), submitting: false),
        bloc: bloc,
      );
      expect(find.text('3 colis · 9 kg'), findsOneWidget);
      final l = lookupAppLocalizations(AppL10n.fr);
      expect(find.text(l.pendingCertifyTitle(3)), findsOneWidget);
      await tester.tap(find.text(l.pendingCertifyYes));
      final event =
          verify(() => bloc.add(captureAny())).captured.single
              as PendingAnswerSubmitted;
      expect(event.answer, PendingAnswer.certifyAll);
    });

    testWidgets('total « 3 parcels · 9 kg » en anglais', (tester) async {
      await pumpPendingScreen(
        tester,
        CertifyAllScreen(screen: _group(), submitting: false),
        bloc: mockPendingBloc(),
        locale: AppL10n.en,
      );
      expect(find.text('3 parcels · 9 kg'), findsOneWidget);
    });

    testWidgets('un poids manque : le nombre de colis seul', (tester) async {
      await pumpPendingScreen(
        tester,
        CertifyAllScreen(screen: _group(weights: false), submitting: false),
        bloc: mockPendingBloc(),
      );
      expect(find.text('3 colis'), findsOneWidget);
      expect(find.textContaining('kg ·'), findsNothing);
    });
  });

  group('écran 4', () {
    testWidgets('titre élidé et « Passer »', (tester) async {
      final bloc = mockPendingBloc();
      await pumpPendingScreen(
        tester,
        HandoverPhotosScreen(step: PendingPhotos([_target('d1', 'Awa S.')])),
        bloc: bloc,
      );
      final l = lookupAppLocalizations(AppL10n.fr);
      expect(find.text("Photographiez le colis d'Awa"), findsOneWidget);
      await tester.tap(find.text(l.pendingPhotoTake));
      await tester.tap(find.text(l.pendingPhotoSkip));
      final events = verify(() => bloc.add(captureAny())).captured;
      expect((events.first as PendingPhotoRequested).declarationId, 'd1');
      expect(events.last, isA<PendingPhotosFinished>());
    });

    testWidgets('photo envoyée : « Photo prise » et « Terminer »', (
      tester,
    ) async {
      await pumpPendingScreen(
        tester,
        HandoverPhotosScreen(
          step: PendingPhotos([
            _target('d1', 'Moussa D.', PhotoSlotStatus.done),
          ]),
        ),
        bloc: mockPendingBloc(),
      );
      final l = lookupAppLocalizations(AppL10n.fr);
      expect(find.text('Photographiez le colis de Moussa'), findsOneWidget);
      expect(find.text(l.pendingPhotoTaken), findsOneWidget);
      expect(find.text(l.pendingPhotoDone), findsOneWidget);
      expect(find.text(l.pendingPhotoTake), findsNothing);
    });
  });

  group('écran 2b', () {
    testWidgets('trois emplacements : vide, envoi, fait, échec', (
      tester,
    ) async {
      final bloc = mockPendingBloc();
      await pumpPendingScreen(
        tester,
        HandoverPhotosScreen(
          step: PendingPhotos([
            _target('d1', 'Moussa D.'),
            _target('d2', 'Awa S.', PhotoSlotStatus.uploading),
            _target('d3', 'Ibrahima K.', PhotoSlotStatus.done),
            _target('d4', 'Fatou N.', PhotoSlotStatus.failed),
          ]),
        ),
        bloc: bloc,
      );
      final l = lookupAppLocalizations(AppL10n.fr);
      expect(find.byType(PhotoSlot), findsNWidgets(4));
      expect(find.text(l.pendingPhotosBadge(4).toUpperCase()), findsOneWidget);
      expect(find.text(l.pendingPhotoTaken), findsOneWidget);
      expect(
        find.text('${l.pendingPhotoFailed} · ${l.commonRetry}'),
        findsOneWidget,
      );
      // Une photo part : « Terminer » et « Passer » attendent.
      final done = tester.widget<DonyButton>(
        find.widgetWithText(DonyButton, l.pendingPhotoDone),
      );
      expect(done.onPressed, isNull);
      await tester.tap(find.text('Fatou N.'));
      await tester.tap(find.text('Awa S.'));
      final events = verify(() => bloc.add(captureAny())).captured;
      expect(events, hasLength(1));
      expect((events.single as PendingPhotoRequested).declarationId, 'd4');
    });

    testWidgets('sans envoi en cours, « Passer sans photo » termine', (
      tester,
    ) async {
      final bloc = mockPendingBloc();
      await pumpPendingScreen(
        tester,
        HandoverPhotosScreen(
          step: PendingPhotos([
            _target('d1', 'Moussa D.'),
            _target('d2', 'Awa S.'),
          ]),
        ),
        bloc: bloc,
      );
      final l = lookupAppLocalizations(AppL10n.fr);
      await tester.tap(find.text(l.pendingPhotosSkipAll));
      expect(
        verify(() => bloc.add(captureAny())).captured.single,
        isA<PendingPhotosFinished>(),
      );
    });
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('libellés sur une ligne à 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      for (final screen in <Widget>[
        CertifyAllScreen(screen: _group(), submitting: false),
        HandoverPhotosScreen(
          step: PendingPhotos([_target('d1', 'MAXIMILIENNE D.')]),
        ),
        HandoverPhotosScreen(
          step: PendingPhotos([
            _target('d1', 'Moussa D.'),
            _target('d2', 'Awa S.', PhotoSlotStatus.failed),
          ]),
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
