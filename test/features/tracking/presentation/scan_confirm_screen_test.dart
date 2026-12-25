import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/design/widgets/dony_button.dart';
import 'package:dony/core/design/widgets/dony_replay_mask.dart';
import 'package:dony/core/design/widgets/dony_snackbar.dart';
import 'package:dony/core/design/widgets/dony_success_screen.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/ratings/bloc/delivery_rating_cubit.dart';
import 'package:dony/features/ratings/bloc/rating_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_event.dart';
import 'package:dony/features/ratings/bloc/rating_state.dart';
import 'package:dony/features/ratings/data/rating_entry_resolver.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_bottom_sheet.dart';
import 'package:dony/features/tracking/bloc/pickup_code_request_cubit.dart';
import 'package:dony/features/tracking/bloc/tracking_bloc.dart';
import 'package:dony/features/tracking/bloc/tracking_event.dart';
import 'package:dony/features/tracking/bloc/tracking_state.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/data/models/tracking_event_model.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:dony/features/tracking/presentation/screens/scan_confirm_screen.dart';
import 'package:dony/features/tracking/presentation/widgets/delivery_departure_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/l10n_test_helpers.dart';

class MockTrackingBloc extends MockBloc<TrackingEvent, TrackingState>
    implements TrackingBloc {}

class MockRatingBloc extends MockBloc<RatingEvent, RatingState>
    implements RatingBloc {
  MockRatingBloc() {
    when(() => state).thenReturn(const RatingInitial());
    whenListen(this, const Stream<RatingState>.empty());
  }
}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {
  MockAuthBloc([AuthState initial = const AuthInitial()]) {
    when(() => state).thenReturn(initial);
  }
}

class _MockBids extends Mock implements BidRepository {}

class _MockResolver extends Mock implements RatingEntryResolver {}

/// Identifiant du compte connecté dans les tests de notation.
const _me = 'traveler-me';

AuthState _signedIn(String id) => AuthAuthenticated(
  UserModel(id: id, roles: const [], kycStatus: 'VERIFIED', status: 'ACTIVE'),
);

/// Notation après la livraison : [travelerId] est le titulaire de l'annonce
/// lu sur le colis, [entry] ce que dit la file des avis.
DeliveryRatingCubit _ratingCubit({
  String? travelerId,
  RatingEntry entry = RatingEntry.legacy,
  Future<RatingEntry>? pending,
  List<_MockResolver>? resolverOut,
}) {
  final bids = _MockBids();
  final resolver = _MockResolver();
  resolverOut?.add(resolver);
  when(() => bids.getBidById(any())).thenAnswer(
    (_) async => BidModel(
      id: 'bid-123',
      announcementId: 'a1',
      senderId: 's1',
      travelerId: travelerId,
      status: 'DELIVERED',
      createdAt: DateTime(2026, 12),
      updatedAt: DateTime(2026, 12),
    ),
  );
  when(
    () => resolver.forBid(any()),
  ).thenAnswer((_) => pending ?? Future.value(entry));
  return DeliveryRatingCubit(bids, resolver);
}

class _MockTrackingRepository extends Mock implements TrackingRepository {}

class _MockAnalyticsService extends Mock implements AnalyticsService {}

TrackingEventModel _fakeEvent({String eventType = 'DEPART'}) =>
    TrackingEventModel(
      id: 'evt-1',
      bidId: 'bid-123',
      eventType: eventType,
      scannedAt: DateTime.now(),
      createdAt: DateTime.now(),
    );

Widget _wrap(
  String etape,
  MockTrackingBloc bloc, {
  String? photoPath,
  double? gpsLat,
  double? gpsLon,
  String? gpsLabel,
  ScanMethod? scanMethod,
  DeliveryWindow? deliveryWindow,
  DeliveryRatingCubit? ratingCubit,
  AuthState auth = const AuthInitial(),
  String? cashToCollect,
}) {
  // Vraie route de l'écran : la fin du scan referme les étapes du flux
  // (`leaveScanFlow`), puis retombe sur l'onglet Suivi s'il n'y a rien dessous.
  final router = GoRouter(
    initialLocation: '/tracking/scan/confirm',
    routes: [
      GoRoute(
        path: '/tracking/scan/confirm',
        builder: (_, _) => MultiBlocProvider(
          providers: [
            BlocProvider<TrackingBloc>.value(value: bloc),
            BlocProvider<RatingBloc>(create: (_) => MockRatingBloc()),
            BlocProvider<AuthBloc>(create: (_) => MockAuthBloc(auth)),
            BlocProvider<DeliveryRatingCubit>(
              create: (_) => ratingCubit ?? _ratingCubit(),
            ),
          ],
          child: ScanConfirmScreen(
            bidId: 'bid-123',
            etape: etape,
            packageLabel: 'DON-TEST01',
            photoPath: photoPath,
            gpsLat: gpsLat,
            gpsLon: gpsLon,
            gpsLabel: gpsLabel,
            scanMethod: scanMethod,
            deliveryWindow: deliveryWindow,
            cashToCollect: cashToCollect,
          ),
        ),
      ),
      GoRoute(
        path: '/tracking',
        builder: (_, _) => const Scaffold(body: Text('hub')),
      ),
      GoRoute(
        path: '/ratings/pending',
        builder: (_, state) => Scaffold(body: Text('file ${state.uri}')),
      ),
    ],
  );
  return MaterialApp.router(theme: AppTheme.light(), routerConfig: router);
}

void main() {
  setUpAll(() {
    registerFallbackValue(QrScanSubmitRequested(bidId: '', eventType: ''));
    registerFallbackValue(ConfirmDeliveryRequested(bidId: '', code: ''));
  });

  // ─── DEPART — basic UI ────────────────────────────────────────────────────
  testWidgets('DEPART — pas de champ code, bouton Valider', (tester) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('DEPART', bloc));
    await tester.pump();
    expect(find.text('Valider la lecture'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  // ─── ARRIVEE — code field visible ─────────────────────────────────────────
  testWidgets('ARRIVEE — champ code visible + bouton Confirmer', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('ARRIVEE', bloc));
    await tester.pump();
    expect(find.text('Confirmer la livraison'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  // ─── DEPART — tap Valider dispatches event ────────────────────────────────
  testWidgets('DEPART — tap Valider dispatch QrScanSubmitRequested', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('DEPART', bloc));
    await tester.pump();
    await tester.tap(find.text('Valider la lecture'));
    await tester.pump();
    verify(() => bloc.add(any(that: isA<QrScanSubmitRequested>()))).called(1);
  });

  // ─── packageLabel recap ────────────────────────────────────────────────────
  testWidgets('affiche recap avec packageLabel', (tester) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('DEPART', bloc));
    await tester.pump();
    expect(find.text('DON-TEST01'), findsOneWidget);
  });

  // ─── ARRIVEE — clavier ouvert : le bouton reste visible (FLUTTER-BN, BF) ───
  testWidgets(
    'ARRIVEE — clavier ouvert : le bouton reste au-dessus du clavier',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 450);
      addTearDown(tester.view.reset);

      final bloc = MockTrackingBloc();
      when(() => bloc.state).thenReturn(TrackingInitial());
      whenListen(bloc, const Stream<TrackingState>.empty());
      await tester.pumpWidget(_wrap('ARRIVEE', bloc));
      await tester.pump();

      final button = find.text('Confirmer la livraison');
      expect(button, findsOneWidget);
      // Sans défilement : le bas du bouton est au-dessus du clavier (450 px).
      expect(tester.getBottomLeft(button).dy, lessThanOrEqualTo(1280 - 450));
      expect(tester.getTopLeft(button).dy, greaterThan(0));
    },
  );

  // ─── ARRIVEE — code too short → no dispatch ───────────────────────────────
  testWidgets('ARRIVEE — code < 6 chiffres → pas de dispatch', (tester) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('ARRIVEE', bloc));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '123');
    await tester.pump();
    await tester.tap(find.text('Confirmer la livraison'));
    await tester.pump();
    verifyNever(() => bloc.add(any(that: isA<ConfirmDeliveryRequested>())));
    // Le refus est expliqué (FLUTTER-BA) : il passait pour une panne.
    expect(
      find.text('Le code de retrait contient 6 chiffres.'),
      findsOneWidget,
    );
  });

  testWidgets('ARRIVEE — code collé avec espace : chiffres seuls gardés', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('ARRIVEE', bloc));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '123 456');
    await tester.pump();
    await tester.tap(find.text('Confirmer la livraison'));
    await tester.pump();
    verify(
      () => bloc.add(
        any(
          that: isA<ConfirmDeliveryRequested>().having(
            (e) => e.code,
            'code',
            '123456',
          ),
        ),
      ),
    ).called(1);
  });

  // ─── ARRIVEE — code = 6 → dispatches ConfirmDeliveryRequested ────────────
  testWidgets('ARRIVEE — code 6 chiffres → dispatch ConfirmDeliveryRequested', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('ARRIVEE', bloc));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '654321');
    await tester.pump();
    await tester.tap(find.text('Confirmer la livraison'));
    await tester.pump();
    verify(
      () => bloc.add(any(that: isA<ConfirmDeliveryRequested>())),
    ).called(1);
  });

  testWidgets(
    'ARRIVEE — la photo prise est transmise à ConfirmDeliveryRequested',
    (tester) async {
      final bloc = MockTrackingBloc();
      when(() => bloc.state).thenReturn(TrackingInitial());
      whenListen(bloc, const Stream<TrackingState>.empty());
      await tester.pumpWidget(
        _wrap('ARRIVEE', bloc, photoPath: '/tmp/arrivee_photo.jpg'),
      );
      await tester.pump();
      await tester.enterText(find.byType(TextField), '654321');
      await tester.pump();
      await tester.tap(find.text('Confirmer la livraison'));
      await tester.pump();
      final event =
          verify(() => bloc.add(captureAny())).captured.single
              as ConfirmDeliveryRequested;
      expect(event.code, '654321');
      expect(event.photo?.path, '/tmp/arrivee_photo.jpg');
      expect(event.scanMethod, isNull);
    },
  );

  testWidgets('la provenance reçue part avec l\'étape et la remise', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('DEPART', bloc, scanMethod: ScanMethod.qr));
    await tester.pump();
    await tester.tap(find.text('Valider la lecture'));
    await tester.pump();
    final scan =
        verify(() => bloc.add(captureAny())).captured.single
            as QrScanSubmitRequested;
    expect(scan.scanMethod, ScanMethod.qr);

    await tester.pumpWidget(
      _wrap('ARRIVEE', bloc, scanMethod: ScanMethod.manual),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextField), '654321');
    await tester.pump();
    await tester.tap(find.text('Confirmer la livraison'));
    await tester.pump();
    final delivery =
        verify(() => bloc.add(captureAny())).captured.single
            as ConfirmDeliveryRequested;
    expect(delivery.scanMethod, ScanMethod.manual);
  });

  // ─── Loading state — CircularProgressIndicator shown ────────────────────
  testWidgets('état QrScanSubmitting — spinner affiché dans le bouton', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(QrScanSubmitting());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('DEPART', bloc));
    await tester.pump();
    // DonyButton in isLoading state shows CircularProgressIndicator
    expect(find.byType(CircularProgressIndicator), findsAtLeastNWidgets(1));
  });

  // ─── QrScanSuccess → showDialog ──────────────────────────────────────────
  testWidgets('état QrScanSuccess — affiche dialogue succès', (tester) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, Stream.fromIterable([QrScanSuccess(_fakeEvent())]));
    await tester.pumpWidget(_wrap('DEPART', bloc));
    await tester.pumpAndSettle();
    expect(find.text('Lecture enregistrée !'), findsOneWidget);
  });

  // ─── QrScanQueued → showDialog ────────────────────────────────────────────
  testWidgets('état QrScanQueued — affiche dialogue hors-ligne', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, Stream.fromIterable([QrScanQueued()]));
    await tester.pumpWidget(_wrap('DEPART', bloc));
    await tester.pumpAndSettle();
    expect(find.text('Lecture en attente'), findsOneWidget);
  });

  // ─── DeliveryConfirmSuccess → DonySuccessScreen ──────────────────────────
  testWidgets('état DeliveryConfirmSuccess — affiche DonySuccessScreen livré', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(
      bloc,
      Stream.fromIterable([
        DeliveryConfirmSuccess(_fakeEvent(eventType: 'ARRIVEE')),
      ]),
    );
    await tester.pumpWidget(_wrap('ARRIVEE', bloc));
    await tester.pumpAndSettle();
    expect(find.byType(DonySuccessScreen), findsOneWidget);
    expect(find.text('Colis livré !'), findsOneWidget);
  });

  // ─── Photo refusée par le serveur → avertissement ────────────────────────
  testWidgets('DeliveryConfirmSuccess photo refusée — avertit, livré quand '
      'même', (tester) async {
    DonySnackbar.clearDedup();
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(
      bloc,
      Stream.fromIterable([
        DeliveryConfirmSuccess(
          _fakeEvent(eventType: 'ARRIVEE'),
          photoDropped: true,
        ),
      ]),
    );
    await tester.pumpWidget(_wrap('ARRIVEE', bloc));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.text(
        'Étape enregistrée sans photo : la photo a été refusée par le '
        'serveur.',
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle(const Duration(seconds: 10));
    expect(find.byType(DonySuccessScreen), findsOneWidget);
  });

  testWidgets('QrScanSuccess photo refusée — avertit', (tester) async {
    DonySnackbar.clearDedup();
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(
      bloc,
      Stream.fromIterable([QrScanSuccess(_fakeEvent(), photoDropped: true)]),
    );
    await tester.pumpWidget(_wrap('DEPART', bloc));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.text(
        'Étape enregistrée sans photo : la photo a été refusée par le '
        'serveur.',
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('QrScanSuccess photo envoyée — aucun avertissement', (
    tester,
  ) async {
    DonySnackbar.clearDedup();
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, Stream.fromIterable([QrScanSuccess(_fakeEvent())]));
    await tester.pumpWidget(_wrap('DEPART', bloc));
    await tester.pumpAndSettle();
    expect(find.textContaining('Étape enregistrée sans photo'), findsNothing);
  });

  // ─── QrScanError → affiche message erreur ────────────────────────────────
  testWidgets('état QrScanError — affiche message erreur', (tester) async {
    final bloc = MockTrackingBloc();
    const err = NetworkException('Erreur serveur');
    when(() => bloc.state).thenReturn(QrScanError(err));
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('DEPART', bloc));
    await tester.pump();
    // Error message is shown via ErrorPresenter — just verify no crash
    expect(find.byType(Scaffold), findsOneWidget);
  });

  // ─── DeliveryConfirmError → affiche message erreur ───────────────────────
  testWidgets('état DeliveryConfirmError — affiche message erreur', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    const err = NetworkException('Code invalide');
    when(() => bloc.state).thenReturn(DeliveryConfirmError(err));
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('ARRIVEE', bloc));
    await tester.pump();
    expect(find.byType(Scaffold), findsOneWidget);
  });

  // Le refus du premier code restait écrit sous le bouton pendant la saisie du
  // bon : le voyageur croyait que le nouveau code était faux lui aussi.
  testWidgets('ARRIVEE — le refus s\'efface dès que le code change', (
    tester,
  ) async {
    const refused =
        'Le code saisi est incorrect. Vérifiez auprès de '
        'l\'expéditeur.';
    final bloc = MockTrackingBloc();
    final states = StreamController<TrackingState>.broadcast();
    addTearDown(states.close);
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, states.stream, initialState: TrackingInitial());
    await tester.pumpWidget(_wrap('ARRIVEE', bloc));
    await tester.enterText(find.byType(TextField), '111111');
    await tester.tap(find.byKey(const Key('scan-confirm-submit')));
    await tester.pump();
    states.add(
      DeliveryConfirmError(
        const ValidationException('x', code: 'code-incorrect'),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text(refused), findsOneWidget);

    await tester.enterText(find.byType(TextField), '11111');
    await tester.pump();
    expect(find.text(refused), findsNothing);
  });

  // ─── GPS display ─────────────────────────────────────────────────────────
  testWidgets('affiche le nom du lieu quand gpsLabel est fourni', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(
      _wrap('DEPART', bloc, gpsLat: 48.8566, gpsLon: 2.3522, gpsLabel: 'Paris'),
    );
    await tester.pump();
    expect(find.text('Paris'), findsOneWidget);
    expect(find.textContaining('48.8566'), findsNothing);
    expect(find.textContaining('2.3522'), findsNothing);
  });

  // Sentry FLUTTER-3W : sur un écran de 360 dp (Redmi), une adresse issue du
  // géocodage inverse débordait de la pastille de lieu de 1 à 3 px à droite.
  testWidgets('une adresse longue tient dans la pastille de lieu en 360 dp', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    const address =
        '12 avenue du Général de Gaulle, Villeneuve-Saint-Georges, '
        'Île-de-France, France';
    await tester.pumpWidget(
      _wrap('DEPART', bloc, gpsLat: 48.73, gpsLon: 2.45, gpsLabel: address),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text(address), findsOneWidget);
  });

  // ─── "Reprendre photo" visible si photoPath fourni ───────────────────────
  testWidgets('bouton Reprendre la photo visible si photoPath fourni', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(
      _wrap('DEPART', bloc, photoPath: '/tmp/fake_photo.jpg'),
    );
    await tester.pump();
    expect(find.text('Reprendre la photo'), findsOneWidget);
  });

  // ─── "Reprendre photo" absent sans photoPath ─────────────────────────────
  testWidgets('bouton Reprendre la photo absent sans photoPath', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('DEPART', bloc));
    await tester.pump();
    expect(find.text('Reprendre la photo'), findsNothing);
  });

  // ─── TRANSIT etape chip ───────────────────────────────────────────────────
  testWidgets('TRANSIT — chip étape Transit affiché', (tester) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('TRANSIT', bloc));
    await tester.pump();
    expect(find.text('Transit à valider'), findsOneWidget);
  });

  // « Arrivée enregistrée » s'affichait avant que l'étape soit validée.
  testWidgets('ARRIVEE — la pastille ne dit pas l\'étape déjà enregistrée', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('ARRIVEE', bloc));
    await tester.pump();
    expect(find.text('Arrivée à valider'), findsOneWidget);
    expect(find.textContaining('enregistré'), findsNothing);
  });

  // ─── anglais — titre, chip et bouton traduits ────────────────────────────
  testWidgets('anglais — titre, chip et bouton traduits', (tester) async {
    useEnglish();
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('DEPART', bloc));
    await tester.pump();
    expect(find.text('Confirm scan'), findsOneWidget);
    expect(find.text('Collection to confirm'), findsOneWidget);
    expect(find.text('Validate scan'), findsOneWidget);
  });

  // ─── DeliveryConfirmSuccess — RatingBottomSheet non simultané ────────────
  testWidgets(
    'DeliveryConfirmSuccess — RatingBottomSheet pas affiché en même temps que l\'écran succès',
    (tester) async {
      final bloc = MockTrackingBloc();
      when(() => bloc.state).thenReturn(TrackingInitial());
      whenListen(
        bloc,
        Stream.fromIterable([
          DeliveryConfirmSuccess(_fakeEvent(eventType: 'ARRIVEE')),
        ]),
      );
      await tester.pumpWidget(_wrap('ARRIVEE', bloc));
      await tester.pumpAndSettle();
      // Écran succès visible
      expect(find.text('Colis livré !'), findsOneWidget);
      // Rating sheet PAS affiché en même temps (régression)
      expect(find.textContaining('Évaluer'), findsNothing);
    },
  );

  // ─── DeliveryConfirmSuccess — bouton Terminer présent ────────────────────
  testWidgets('DeliveryConfirmSuccess — bouton Terminer présent', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(
      bloc,
      Stream.fromIterable([
        DeliveryConfirmSuccess(_fakeEvent(eventType: 'ARRIVEE')),
      ]),
    );
    await tester.pumpWidget(_wrap('ARRIVEE', bloc));
    await tester.pumpAndSettle();
    expect(find.text('Colis livré !'), findsOneWidget);
    expect(find.text('Terminer'), findsOneWidget);
  });

  // ─── DeliveryConfirmSuccess — tap Terminer : RatingBottomSheet puis /tracking
  testWidgets(
    'DeliveryConfirmSuccess — titulaire, colis hors file : tap Terminer '
    'affiche RatingBottomSheet puis navigue vers /tracking après fermeture',
    (tester) async {
      final bloc = MockTrackingBloc();
      when(() => bloc.state).thenReturn(TrackingInitial());
      whenListen(
        bloc,
        Stream.fromIterable([
          DeliveryConfirmSuccess(_fakeEvent(eventType: 'ARRIVEE')),
        ]),
      );
      await tester.pumpWidget(
        _wrap(
          'ARRIVEE',
          bloc,
          auth: _signedIn(_me),
          ratingCubit: _ratingCubit(travelerId: _me),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DonySuccessScreen), findsOneWidget);

      await tester.tap(find.text('Terminer'));
      await tester.pump(); // déclenche l'appel async RatingBottomSheet.show
      await tester.pumpAndSettle(); // animation d'ouverture de la sheet

      expect(tester.takeException(), isNull);
      expect(find.byType(RatingBottomSheet), findsOneWidget);
      // Toujours sur l'écran succès tant que la sheet n'est pas fermée.
      expect(find.text('hub'), findsNothing);

      // Ferme la sheet comme le ferait l'utilisateur.
      final sheetContext = tester.element(find.byType(RatingBottomSheet));
      Navigator.of(sheetContext).pop();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(RatingBottomSheet), findsNothing);
      expect(find.text('hub'), findsOneWidget);
    },
  );

  // ─── Notation : seulement le voyageur titulaire de l'annonce ─────────────
  group('Terminer et la file des avis', () {
    MockTrackingBloc delivered() {
      final bloc = MockTrackingBloc();
      when(() => bloc.state).thenReturn(TrackingInitial());
      whenListen(
        bloc,
        Stream.fromIterable([
          DeliveryConfirmSuccess(_fakeEvent(eventType: 'ARRIVEE')),
        ]),
      );
      return bloc;
    }

    testWidgets('titulaire : Terminer ouvre la file placée sur le colis', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          'ARRIVEE',
          delivered(),
          auth: _signedIn(_me),
          ratingCubit: _ratingCubit(travelerId: _me, entry: RatingEntry.queue),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Terminer'));
      await tester.pumpAndSettle();

      expect(
        find.text('file /ratings/pending?focus=bid-123&source=scan'),
        findsOneWidget,
      );
      expect(find.byType(RatingBottomSheet), findsNothing);
    });

    testWidgets('double appui sur Terminer : chargeur, file ouverte une fois', (
      tester,
    ) async {
      final gate = Completer<RatingEntry>();
      final resolvers = <_MockResolver>[];
      await tester.pumpWidget(
        _wrap(
          'ARRIVEE',
          delivered(),
          auth: _signedIn(_me),
          ratingCubit: _ratingCubit(
            travelerId: _me,
            pending: gate.future,
            resolverOut: resolvers,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Terminer'));
      await tester.pump();
      await tester.pump();
      final cta = tester.widget<DonyButton>(
        find
            .descendant(
              of: find.byType(DonySuccessScreen),
              matching: find.byType(DonyButton),
            )
            .first,
      );
      expect(cta.isLoading, isTrue);
      await tester.tap(find.byWidget(cta), warnIfMissed: false);
      await tester.pump();

      gate.complete(RatingEntry.queue);
      await tester.pumpAndSettle();

      expect(
        find.text('file /ratings/pending?focus=bid-123&source=scan'),
        findsOneWidget,
      );
      verify(() => resolvers.single.forBid('bid-123')).called(1);
    });

    testWidgets('porteur d\'une société : aucune notation, Terminer ramène '
        'au Suivi', (tester) async {
      await tester.pumpWidget(
        _wrap(
          'ARRIVEE',
          delivered(),
          auth: _signedIn('porteur'),
          ratingCubit: _ratingCubit(
            travelerId: 'societe',
            entry: RatingEntry.queue,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Terminer'));
      await tester.pumpAndSettle();

      expect(find.byType(RatingBottomSheet), findsNothing);
      expect(find.textContaining('/ratings/pending'), findsNothing);
      expect(find.text('hub'), findsOneWidget);
    });
  });

  // ─── Livraison avant le départ du trajet (FLUTTER-CB, back #419) ─────────
  group('ARRIVEE — verrou avant le départ', () {
    DonyButton submit(WidgetTester tester) =>
        tester.widget<DonyButton>(find.byKey(const Key('scan-confirm-submit')));

    MockTrackingBloc idleBloc() {
      final bloc = MockTrackingBloc();
      when(() => bloc.state).thenReturn(TrackingInitial());
      whenListen(bloc, const Stream<TrackingState>.empty());
      return bloc;
    }

    testWidgets('départ à venir : bouton désactivé, explication affichée', (
      tester,
    ) async {
      final bloc = idleBloc();
      await tester.pumpWidget(
        _wrap(
          'ARRIVEE',
          bloc,
          deliveryWindow: DeliveryWindow(
            departure: DateTime.now().add(const Duration(days: 2)),
            hasTime: true,
          ),
        ),
      );
      await tester.pump();

      expect(submit(tester).onPressed, isNull);
      expect(
        find.textContaining('Disponible après le départ du trajet (le'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), '654321');
      await tester.tap(find.byKey(const Key('scan-confirm-submit')));
      await tester.pump();
      verifyNever(() => bloc.add(any(that: isA<ConfirmDeliveryRequested>())));
    });

    testWidgets('départ passé : bouton actif, aucune explication', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          'ARRIVEE',
          idleBloc(),
          deliveryWindow: DeliveryWindow(
            departure: DateTime.now().subtract(const Duration(hours: 1)),
            hasTime: true,
          ),
        ),
      );
      await tester.pump();

      expect(submit(tester).onPressed, isNotNull);
      expect(find.byKey(const Key('delivery-locked-hint')), findsNothing);
    });

    testWidgets('départ inconnu : bouton actif (le serveur tranche)', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap('ARRIVEE', idleBloc()));
      await tester.pump();

      expect(submit(tester).onPressed, isNotNull);
      expect(find.byKey(const Key('delivery-locked-hint')), findsNothing);
    });

    testWidgets('DEPART : jamais verrouillé par le départ', (tester) async {
      await tester.pumpWidget(
        _wrap(
          'DEPART',
          idleBloc(),
          deliveryWindow: DeliveryWindow(
            departure: DateTime.now().add(const Duration(days: 2)),
            hasTime: true,
          ),
        ),
      );
      await tester.pump();

      expect(submit(tester).onPressed, isNotNull);
    });

    testWidgets(
      '422 trip-not-departed : message du catalogue, code saisi conservé',
      (tester) async {
        final bloc = MockTrackingBloc();
        when(() => bloc.state).thenReturn(TrackingInitial());
        final states = StreamController<TrackingState>();
        addTearDown(states.close);
        whenListen(bloc, states.stream);
        await tester.pumpWidget(_wrap('ARRIVEE', bloc));
        await tester.pump();
        await tester.enterText(find.byType(TextField), '654321');
        await tester.pump();

        const err = ValidationException(
          'Trip has not departed yet',
          code: 'trip-not-departed',
        );
        when(() => bloc.state).thenReturn(DeliveryConfirmError(err));
        states.add(DeliveryConfirmError(err));
        await tester.pump();

        expect(
          find.text(
            "La livraison ne peut être confirmée qu'après le départ du "
            'trajet. Réessayez après le trajet.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Trip has not departed'), findsNothing);
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.controller!.text, '654321');
        expect(submit(tester).onPressed, isNotNull);
      },
    );
  });

  // FLUTTER-G2 (back #461) : code bloqué ou expiré, le voyageur demande un
  // nouveau code à l'expéditeur sans quitter l'écran.
  group('demande de nouveau code', () {
    late _MockTrackingRepository repository;

    setUp(() {
      repository = _MockTrackingRepository();
      final analytics = _MockAnalyticsService();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      getIt.registerFactory<PickupCodeRequestCubit>(
        () => PickupCodeRequestCubit(repository, analytics),
      );
    });

    tearDown(() => getIt.unregister<PickupCodeRequestCubit>());

    for (final code in ['code-blocked', 'code-expired']) {
      testWidgets('$code : bouton affiché, l\'appui prévient l\'expéditeur', (
        tester,
      ) async {
        when(() => repository.requestNewCode('bid-123')).thenAnswer(
          (_) async => (requestedAt: null, nextRequestAllowedAt: null),
        );
        final bloc = MockTrackingBloc();
        when(() => bloc.state).thenReturn(
          DeliveryConfirmError(ValidationException('x', code: code)),
        );
        whenListen(bloc, const Stream<TrackingState>.empty());
        await tester.pumpWidget(_wrap('ARRIVEE', bloc));
        await tester.pump();

        expect(
          find.byKey(const Key('scan-confirm-code-request')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('pickup-code-request-button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        verify(() => repository.requestNewCode('bid-123')).called(1);
        expect(
          find.byKey(const Key('pickup-code-request-sent')),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 5));
      });
    }

    testWidgets('code incorrect : pas de bouton de demande', (tester) async {
      final bloc = MockTrackingBloc();
      when(() => bloc.state).thenReturn(
        DeliveryConfirmError(
          const ValidationException('x', code: 'code-incorrect'),
        ),
      );
      whenListen(bloc, const Stream<TrackingState>.empty());
      await tester.pumpWidget(_wrap('ARRIVEE', bloc));
      await tester.pump();

      expect(find.byKey(const Key('scan-confirm-code-request')), findsNothing);
    });
  });

  // T9 : la feuille « Vous livrez … ? » est celle du magasinier (spec §6,
  // passage 4 « Magasinier saisit le code, confirme (écrans 19, 26) » ;
  // « Sans magasin d'arrivée, rien ne change à l'arrivée »). Le voyageur
  // garde son parcours : un toucher, l'envoi part, sans feuille de plus.
  testWidgets('scan_confirm_screen_existing_flow_unchanged_for_traveler', (
    tester,
  ) async {
    final bloc = MockTrackingBloc();
    when(() => bloc.state).thenReturn(TrackingInitial());
    whenListen(bloc, const Stream<TrackingState>.empty());
    await tester.pumpWidget(_wrap('ARRIVEE', bloc));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '654321');
    await tester.pump();
    await tester.tap(find.byKey(const Key('scan-confirm-submit')));
    await tester.pump();

    verify(
      () => bloc.add(
        any(
          that: isA<ConfirmDeliveryRequested>()
              .having((e) => e.bidId, 'bidId', 'bid-123')
              .having((e) => e.code, 'code', '654321'),
        ),
      ),
    ).called(1);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.textContaining('Vous livrez'), findsNothing);
    expect(find.textContaining('Vous ne pourrez plus annuler'), findsNothing);
  });

  group('espèces à la livraison (commande en ligne, lot 4)', () {
    const amount = '32,10 €';
    final submit = find.byKey(const Key('scan-confirm-submit'));
    final check = find.byKey(const Key('scan-confirm-cash-check'));

    bool enabled(WidgetTester tester) =>
        tester.widget<DonyButton>(submit).onPressed != null;

    testWidgets('cash parcel: confirm stays disabled until the money is '
        'ticked', (tester) async {
      final bloc = MockTrackingBloc();
      when(() => bloc.state).thenReturn(TrackingInitial());
      whenListen(bloc, const Stream<TrackingState>.empty());
      await tester.pumpWidget(_wrap('ARRIVEE', bloc, cashToCollect: amount));
      await tester.pump();

      expect(
        find.text('Encaissez $amount avant de remettre le colis'),
        findsOneWidget,
      );
      expect(
        find.text(
          "Demandez l'argent, puis le code du destinataire. Sans paiement, "
          "gardez le colis et contactez l'expéditeur.",
        ),
        findsOneWidget,
      );
      // Encart au-dessus du code, masqué du replay.
      final collect = find.byKey(const Key('scan-confirm-cash-collect'));
      expect(
        tester.getBottomLeft(collect).dy,
        lessThan(tester.getTopLeft(find.byType(TextField)).dy),
      );
      expect(
        find.ancestor(of: collect, matching: find.byType(DonyReplayMask)),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), '654321');
      await tester.pump();
      expect(enabled(tester), isFalse);
      await tester.tap(submit, warnIfMissed: false);
      await tester.pump();
      verifyNever(() => bloc.add(any()));

      await tester.ensureVisible(check);
      await tester.tap(check);
      await tester.pump();
      expect(enabled(tester), isTrue);
      await tester.tap(submit);
      await tester.pump();
      // La case reste sur le téléphone : seule la livraison part.
      verify(
        () => bloc.add(
          any(
            that: isA<ConfirmDeliveryRequested>().having(
              (e) => e.code,
              'code',
              '654321',
            ),
          ),
        ),
      ).called(1);

      // Décochée : de nouveau bloqué.
      await tester.tap(check);
      await tester.pump();
      expect(enabled(tester), isFalse);
    });

    testWidgets('case non cochée : le bouton éteint le dit dessous, même '
        'clavier ouvert, et rien ne part', (tester) async {
      final bloc = MockTrackingBloc();
      when(() => bloc.state).thenReturn(TrackingInitial());
      whenListen(bloc, const Stream<TrackingState>.empty());
      await tester.pumpWidget(_wrap('ARRIVEE', bloc, cashToCollect: amount));
      await tester.pump();

      final hint = find.byKey(const Key('scan-confirm-cash-hint'));
      expect(
        tester.widget<Text>(hint).data,
        'Cochez « J\'ai reçu $amount en espèces » pour confirmer.',
      );

      // Clavier ouvert sur le code : la case sort de l'écran, l'indication
      // reste dans la barre du bas, au-dessus du clavier.
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      addTearDown(tester.view.resetViewInsets);
      await tester.enterText(find.byType(TextField), '654321');
      await tester.pump();
      final screen = tester.getSize(find.byType(ScanConfirmScreen));
      expect(tester.getBottomLeft(hint).dy, lessThan(screen.height - 300));
      expect(enabled(tester), isFalse);
      await tester.tap(submit, warnIfMissed: false);
      await tester.pump();
      verifyNever(() => bloc.add(any()));

      // Case cochée : l'indication disparaît.
      tester.view.resetViewInsets();
      await tester.pump();
      await tester.ensureVisible(check);
      await tester.tap(check);
      await tester.pump();
      expect(hint, findsNothing);
      expect(enabled(tester), isTrue);
    });

    testWidgets('without an amount the screen is unchanged', (tester) async {
      final bloc = MockTrackingBloc();
      when(() => bloc.state).thenReturn(TrackingInitial());
      whenListen(bloc, const Stream<TrackingState>.empty());
      await tester.pumpWidget(_wrap('ARRIVEE', bloc));
      await tester.pump();

      expect(find.byKey(const Key('scan-confirm-cash-collect')), findsNothing);
      expect(find.byKey(const Key('scan-confirm-cash-hint')), findsNothing);
      expect(check, findsNothing);
      expect(enabled(tester), isTrue);
    });

    testWidgets('DEPART : jamais d’encart, même avec un montant', (
      tester,
    ) async {
      final bloc = MockTrackingBloc();
      when(() => bloc.state).thenReturn(TrackingInitial());
      whenListen(bloc, const Stream<TrackingState>.empty());
      await tester.pumpWidget(_wrap('DEPART', bloc, cashToCollect: amount));
      await tester.pump();

      expect(find.byKey(const Key('scan-confirm-cash-collect')), findsNothing);
      expect(enabled(tester), isTrue);
    });

    for (final english in [false, true]) {
      testWidgets('360 dp${english ? ' (en)' : ''} : encart, case et '
          'indication sans débordement', (tester) async {
        if (english) useEnglish();
        tester.view.physicalSize = const Size(360 * 3, 2400);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final bloc = MockTrackingBloc();
        when(() => bloc.state).thenReturn(TrackingInitial());
        whenListen(bloc, const Stream<TrackingState>.empty());
        await tester.pumpWidget(
          _wrap('ARRIVEE', bloc, cashToCollect: '1 250 000 F CFA'),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('scan-confirm-cash-hint')), findsOneWidget);
        if (english) {
          expect(
            find.text('Collect 1 250 000 F CFA before handing over the parcel'),
            findsOneWidget,
          );
        }
      });
    }
  });
}
