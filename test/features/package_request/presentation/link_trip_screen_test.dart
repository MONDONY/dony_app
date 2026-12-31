import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/package_request/bloc/negotiation_bloc.dart';
import 'package:dony/features/package_request/data/models/negotiation_thread.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:dony/features/package_request/presentation/screens/traveler/link_trip_screen.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/l10n_test_helpers.dart';
import '../../../helpers/stripe_account_test_doubles.dart';

class MockNegotiationBloc extends MockBloc<NegotiationEvent, NegotiationState>
    implements NegotiationBloc {}

class MockPackageRequestRepository extends Mock
    implements PackageRequestRepository {}

class MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

// ── Helpers ──────────────────────────────────────────────────────────────────

PackageRequest _packageRequest({
  Set<PaymentMethod> methods = const {PaymentMethod.stripe, PaymentMethod.cash},
  String arrivalCity = 'Dakar',
}) => PackageRequest(
  id: 'pr-1',
  senderId: 'sender-1',
  departureCity: 'Paris',
  arrivalCity: arrivalCity,
  departureCountryCode: 'FR',
  arrivalCountryCode: 'SN',
  desiredDate: DateTime(2026, 8, 15),
  dateToleranceDays: 3,
  weightKg: 5,
  parcelSize: ParcelSize.medium,
  transportMode: TransportMode.plane,
  categories: const ['Autre'],
  status: PackageRequestStatus.negotiating,
  createdAt: DateTime(2026),
  acceptedPaymentMethods: methods,
);

NegotiationThread _fakeThread({
  NegotiationThreadStatus status = NegotiationThreadStatus.awaitingTrip,
  Set<PaymentMethod>? availablePaymentMethods,
}) => NegotiationThread(
  id: 't-1',
  packageRequestId: 'pr-1',
  travelerId: 'tr-1',
  travelerTravelDate: DateTime(2026, 8, 15),
  travelerAvailableKg: 10,
  status: status,
  currentPriceEur: 35,
  roundsCount: 1,
  lastActivityAt: DateTime(2026, 5, 10),
  createdAt: DateTime(2026, 5, 10),
  messages: const [],
  availablePaymentMethods: availablePaymentMethods,
);

AnnouncementModel _trip({String id = 'ann-1'}) => AnnouncementModel(
  id: id,
  travelerId: 'trav-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureCountryCode: 'FR',
  arrivalCountryCode: 'SN',
  departureDate: DateTime(2026, 8, 15),
  availableKg: 10,
  totalKg: 23,
  pricePerKg: 7,
  status: 'ACTIVE',
  transportMode: TransportMode.plane,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  acceptedPaymentMethods: const {
    BidPaymentMethod.stripe,
    BidPaymentMethod.cash,
  },
);

typedef _MyTripsResult = ({
  List<AnnouncementModel> announcements,
  int totalElements,
});

_MyTripsResult _emptyTrips() =>
    (announcements: const <AnnouncementModel>[], totalElements: 0);

late MockNegotiationBloc negotiationBloc;
late MockPackageRequestRepository packageRequestRepo;
late MockAnnouncementRepository announcementRepo;

Widget _harness(NegotiationThread thread) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (ctx, _) => MultiBlocProvider(
          providers: [
            BlocProvider<NegotiationBloc>.value(value: negotiationBloc),
            // Fourni à l'échelle de l'app dans `app.dart` : la sheet de
            // blocage 422 le lit pour distinguer « activation à faire » de
            // « pays que Stripe ne couvre pas ».
            BlocProvider<StripeAccountBloc>.value(
              value: stubStripeAccountBloc(),
            ),
          ],
          child: LinkTripScreen(thread: thread),
        ),
      ),
    ],
  );
  return MaterialApp.router(routerConfig: router, theme: AppTheme.light());
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(
      const NegotiationSubmitTripRequested(
        threadId: '',
        travelerAnnouncementId: '',
        paymentMethod: PaymentMethod.stripe,
      ),
    );
    registerFallbackValue(
      const NegotiationChangeTripRequested(
        threadId: '',
        travelerAnnouncementId: '',
      ),
    );
  });

  setUp(() {
    negotiationBloc = MockNegotiationBloc();
    when(() => negotiationBloc.state).thenReturn(const NegotiationInitial());
    when(() => negotiationBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => negotiationBloc.add(any())).thenReturn(null);

    packageRequestRepo = MockPackageRequestRepository();
    announcementRepo = MockAnnouncementRepository();

    if (getIt.isRegistered<PackageRequestRepository>()) {
      getIt.unregister<PackageRequestRepository>();
    }
    if (getIt.isRegistered<AnnouncementRepository>()) {
      getIt.unregister<AnnouncementRepository>();
    }
    getIt.registerFactory<PackageRequestRepository>(() => packageRequestRepo);
    getIt.registerFactory<AnnouncementRepository>(() => announcementRepo);
  });

  tearDown(() {
    if (getIt.isRegistered<PackageRequestRepository>()) {
      getIt.unregister<PackageRequestRepository>();
    }
    if (getIt.isRegistered<AnnouncementRepository>()) {
      getIt.unregister<AnnouncementRepository>();
    }
  });

  // ── PaymentCapabilityBlock.fromErrorCode — reason → UX mapping (pure) ────

  group('PaymentCapabilityBlock.fromErrorCode', () {
    test('mappe card-capability-required', () {
      expect(
        PaymentCapabilityBlock.fromErrorCode(
          'payment-method/card-capability-required',
        ),
        PaymentCapabilityBlock.cardCapabilityRequired,
      );
    });

    // Le solde du portefeuille ne conditionne plus la liaison d'un trajet : il
    // n'est vérifié qu'au paiement, où le voyageur est invité à recharger. Ces
    // deux reasons ne peuvent donc plus être levées au trip-linking, et ne
    // doivent surtout pas ressusciter une feuille de blocage.
    test('ne mappe plus cash-funds-required', () {
      expect(
        PaymentCapabilityBlock.fromErrorCode(
          'payment-method/cash-funds-required',
        ),
        isNull,
      );
    });

    test('ne mappe plus none-available', () {
      expect(
        PaymentCapabilityBlock.fromErrorCode('payment-method/none-available'),
        isNull,
      );
    });

    test('retourne null pour les anciennes reasons cash-gate retirées', () {
      expect(
        PaymentCapabilityBlock.fromErrorCode(
          'payment-method/traveler-insufficient-funds-cash',
        ),
        isNull,
      );
      expect(
        PaymentCapabilityBlock.fromErrorCode(
          'payment-method/no-commission-card',
        ),
        isNull,
      );
    });

    test('retourne null pour un code inconnu ou absent', () {
      expect(PaymentCapabilityBlock.fromErrorCode('some/other-code'), isNull);
      expect(PaymentCapabilityBlock.fromErrorCode(null), isNull);
    });
  });

  // ── Aperçu lecture seule des modes de paiement ────────────────────────────

  testWidgets('un trajet proche est proposé, avec la ville qui diffère', (
    tester,
  ) async {
    when(
      () => packageRequestRepo.getById(any()),
    ).thenAnswer((_) async => _packageRequest(arrivalCity: 'Thiès'));
    when(
      () => announcementRepo.getMyAnnouncements(),
    ).thenAnswer((_) async => (announcements: [_trip()], totalElements: 1));

    await tester.pumpWidget(_harness(_fakeThread()));
    await tester.pumpAndSettle();

    expect(find.text('Arrive à Dakar, pas à Thiès'), findsOneWidget);
  });

  group('LinkTripScreen — aperçu lecture seule', () {
    testWidgets(
      'avant soumission, affiche les méthodes acceptées par la demande',
      (tester) async {
        when(() => packageRequestRepo.getById(any())).thenAnswer(
          (_) async => _packageRequest(
            methods: {PaymentMethod.stripe, PaymentMethod.cash},
          ),
        );
        when(
          () => announcementRepo.getMyAnnouncements(),
        ).thenAnswer((_) async => _emptyTrips());

        await tester.pumpWidget(_harness(_fakeThread()));
        await tester.pumpAndSettle();

        expect(find.text('L\'expéditeur choisira parmi'), findsOneWidget);
        expect(
          find.byKey(const Key('payment-method-preview-stripe')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('payment-method-preview-cash')),
          findsOneWidget,
        );
        // Read-only: no more selectable chips from the old picker.
        expect(find.byKey(const Key('payment-method-stripe')), findsNothing);
      },
    );

    testWidgets('une fois le trajet lié, préfère la SET calculée côté serveur '
        '(thread.availablePaymentMethods)', (tester) async {
      when(() => packageRequestRepo.getById(any())).thenAnswer(
        (_) async => _packageRequest(
          methods: {PaymentMethod.stripe, PaymentMethod.cash},
        ),
      );
      when(
        () => announcementRepo.getMyAnnouncements(),
      ).thenAnswer((_) async => _emptyTrips());

      await tester.pumpWidget(
        _harness(_fakeThread(availablePaymentMethods: {PaymentMethod.cash})),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('payment-method-preview-cash')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('payment-method-preview-stripe')),
        findsNothing,
      );
    });
  });

  // ── Confirmation : paiement décidé par le back-end, pas par le voyageur ──

  testWidgets('confirmer un trajet dispatch paymentMethod=premier accepté et '
      'useCardForCommission=false (le back-end ignore paymentMethod)', (
    tester,
  ) async {
    when(() => packageRequestRepo.getById(any())).thenAnswer(
      (_) async =>
          _packageRequest(methods: {PaymentMethod.cash, PaymentMethod.stripe}),
    );
    when(
      () => announcementRepo.getMyAnnouncements(),
    ).thenAnswer((_) async => (announcements: [_trip()], totalElements: 1));

    await tester.pumpWidget(_harness(_fakeThread()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('trip-tile-select-inkwell')), findsOneWidget);
    await tester.tap(find.byKey(const Key('trip-tile-select-inkwell')));
    await tester.pumpAndSettle();

    expect(find.text('Confirmer ce trajet'), findsOneWidget);
    await tester.tap(find.text('Confirmer ce trajet'));
    await tester.pump();

    verify(
      () => negotiationBloc.add(
        any(
          that: predicate<NegotiationEvent>(
            (e) =>
                e is NegotiationSubmitTripRequested &&
                e.threadId == 't-1' &&
                e.travelerAnnouncementId == 'ann-1' &&
                e.paymentMethod == PaymentMethod.cash &&
                e.useCardForCommission == false,
            'NegotiationSubmitTripRequested(paymentMethod=cash, '
            'useCardForCommission=false)',
          ),
        ),
      ),
    ).called(1);
  });

  // ── Thread OPEN (change-trip flow) ────────────────────────────────────────

  testWidgets('confirmer un trajet sur un thread OPEN dispatch '
      'NegotiationChangeTripRequested (pas NegotiationSubmitTripRequested)', (
    tester,
  ) async {
    when(() => packageRequestRepo.getById(any())).thenAnswer(
      (_) async =>
          _packageRequest(methods: {PaymentMethod.cash, PaymentMethod.stripe}),
    );
    when(
      () => announcementRepo.getMyAnnouncements(),
    ).thenAnswer((_) async => (announcements: [_trip()], totalElements: 1));

    await tester.pumpWidget(
      _harness(_fakeThread(status: NegotiationThreadStatus.open)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('trip-tile-select-inkwell')), findsOneWidget);
    await tester.tap(find.byKey(const Key('trip-tile-select-inkwell')));
    await tester.pumpAndSettle();

    expect(find.text('Confirmer ce trajet'), findsOneWidget);
    await tester.tap(find.text('Confirmer ce trajet'));
    await tester.pump();

    verify(
      () => negotiationBloc.add(
        any(
          that: predicate<NegotiationEvent>(
            (e) =>
                e is NegotiationChangeTripRequested &&
                e.threadId == 't-1' &&
                e.travelerAnnouncementId == 'ann-1',
            'NegotiationChangeTripRequested(threadId=t-1, '
            'travelerAnnouncementId=ann-1)',
          ),
        ),
      ),
    ).called(1);
    verifyNever(
      () =>
          negotiationBloc.add(any(that: isA<NegotiationSubmitTripRequested>())),
    );
  });

  testWidgets(
    'l\'écran se ferme (pop) quand NegotiationLoaded porte status=open '
    '(changeTrip réussi)',
    (tester) async {
      when(
        () => packageRequestRepo.getById(any()),
      ).thenAnswer((_) async => _packageRequest());
      when(
        () => announcementRepo.getMyAnnouncements(),
      ).thenAnswer((_) async => (announcements: [_trip()], totalElements: 1));

      final controller = StreamController<NegotiationState>.broadcast();
      addTearDown(controller.close);
      whenListen(
        negotiationBloc,
        controller.stream,
        initialState: const NegotiationInitial(),
      );

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (ctx, _) => ElevatedButton(
              onPressed: () => ctx.push('/link-trip'),
              child: const Text('open'),
            ),
          ),
          GoRoute(
            path: '/link-trip',
            builder: (ctx, _) => MultiBlocProvider(
              providers: [
                BlocProvider<NegotiationBloc>.value(value: negotiationBloc),
                BlocProvider<StripeAccountBloc>.value(
                  value: stubStripeAccountBloc(),
                ),
              ],
              child: LinkTripScreen(
                thread: _fakeThread(status: NegotiationThreadStatus.open),
              ),
            ),
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.byType(LinkTripScreen), findsOneWidget);

      controller.add(
        NegotiationLoaded(_fakeThread(status: NegotiationThreadStatus.open)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LinkTripScreen), findsNothing);
    },
  );

  // ── 422 reason → CTA contextuel ───────────────────────────────────────────

  group('LinkTripScreen — 422 reason routing', () {
    Future<void> pumpWithTripSelected(WidgetTester tester) async {
      when(
        () => packageRequestRepo.getById(any()),
      ).thenAnswer((_) async => _packageRequest());
      when(
        () => announcementRepo.getMyAnnouncements(),
      ).thenAnswer((_) async => (announcements: [_trip()], totalElements: 1));

      await tester.pumpWidget(_harness(_fakeThread()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trip-tile-select-inkwell')));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'card-capability-required → sheet « Activer le paiement carte »',
      (tester) async {
        final controller = StreamController<NegotiationState>.broadcast();
        addTearDown(controller.close);
        whenListen(
          negotiationBloc,
          controller.stream,
          initialState: const NegotiationInitial(),
        );

        await pumpWithTripSelected(tester);
        await tester.tap(find.text('Confirmer ce trajet'));
        await tester.pump();

        controller.add(
          const NegotiationError(
            ValidationException(
              'Card capability required',
              code: 'payment-method/card-capability-required',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Paiement carte requis'), findsOneWidget);
        expect(
          find.byKey(const Key('activate-card-payment-cta')),
          findsOneWidget,
        );
        expect(find.text('Activer le paiement carte'), findsOneWidget);
      },
    );

    // Le solde du portefeuille ne bloque plus la liaison d'un trajet : ces deux
    // reasons ne sont plus levées par le back-end au trip-linking, et aucune
    // feuille de blocage ne doit apparaître si elles remontent quand même. Le
    // voyageur est invité à recharger au moment du paiement, pas ici.
    testWidgets('cash-funds-required → aucune feuille de blocage', (
      tester,
    ) async {
      final controller = StreamController<NegotiationState>.broadcast();
      addTearDown(controller.close);
      whenListen(
        negotiationBloc,
        controller.stream,
        initialState: const NegotiationInitial(),
      );

      await pumpWithTripSelected(tester);
      await tester.tap(find.text('Confirmer ce trajet'));
      await tester.pump();

      controller.add(
        const NegotiationError(
          ValidationException(
            'Cash funds required',
            code: 'payment-method/cash-funds-required',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Solde insuffisant'), findsNothing);
      expect(find.text('Recharger mon portefeuille'), findsNothing);
    });

    testWidgets('none-available → aucune feuille de blocage', (tester) async {
      final controller = StreamController<NegotiationState>.broadcast();
      addTearDown(controller.close);
      whenListen(
        negotiationBloc,
        controller.stream,
        initialState: const NegotiationInitial(),
      );

      await pumpWithTripSelected(tester);
      await tester.tap(find.text('Confirmer ce trajet'));
      await tester.pump();

      controller.add(
        const NegotiationError(
          ValidationException(
            'No payment method available',
            code: 'payment-method/none-available',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aucun moyen de paiement disponible'), findsNothing);
      expect(find.byKey(const Key('unlock-cash-payment-cta')), findsNothing);
    });

    // K3 : le detail brut du serveur ('Some unrelated business error') ne doit
    // plus jamais atteindre l'écran — ErrorPresenter.show retombe sur le
    // message générique de validation du catalogue, jamais l'exception.
    testWidgets(
      'reason inconnue → snackbar générique du catalogue (pas de sheet, pas de texte brut)',
      (tester) async {
        final controller = StreamController<NegotiationState>.broadcast();
        addTearDown(controller.close);
        whenListen(
          negotiationBloc,
          controller.stream,
          initialState: const NegotiationInitial(),
        );

        await pumpWithTripSelected(tester);
        await tester.tap(find.text('Confirmer ce trajet'));
        await tester.pump();

        // Le dedup de DonySnackbar est un état statique partagé entre tests :
        // sans ce reset, un warning déjà affiché ailleurs dans le fichier peut
        // masquer silencieusement celui-ci.
        DonySnackbar.clearDedup();
        controller.add(
          const NegotiationError(
            ValidationException(
              'Some unrelated business error',
              code: 'some/other-code',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Paiement carte requis'), findsNothing);
        expect(find.text('Solde insuffisant'), findsNothing);
        expect(find.text('Aucun moyen de paiement disponible'), findsNothing);
        expect(find.text('Some unrelated business error'), findsNothing);
        expect(
          find.text('Vérifiez les informations saisies puis réessayez.'),
          findsOneWidget,
        );
      },
    );
  });

  group('en anglais', () {
    testWidgets(
      'titre de l\'écran, aperçu paiement et bouton de confirmation traduits',
      (tester) async {
        useEnglish();
        when(() => packageRequestRepo.getById(any())).thenAnswer(
          (_) async => _packageRequest(
            methods: {PaymentMethod.stripe, PaymentMethod.cash},
          ),
        );
        when(
          () => announcementRepo.getMyAnnouncements(),
        ).thenAnswer((_) async => (announcements: [_trip()], totalElements: 1));

        await tester.pumpWidget(_harness(_fakeThread()));
        await tester.pumpAndSettle();

        expect(find.text('Link a trip'), findsOneWidget);
        expect(find.text('The sender will choose from'), findsOneWidget);

        await tester.tap(find.byKey(const Key('trip-tile-select-inkwell')));
        await tester.pumpAndSettle();

        expect(find.text('Confirm this trip'), findsOneWidget);
      },
    );

    testWidgets(
      'reason inconnue → le texte anglais du catalogue s\'affiche, jamais le detail brut',
      (tester) async {
        useEnglish();
        when(
          () => packageRequestRepo.getById(any()),
        ).thenAnswer((_) async => _packageRequest());
        when(
          () => announcementRepo.getMyAnnouncements(),
        ).thenAnswer((_) async => (announcements: [_trip()], totalElements: 1));

        final controller = StreamController<NegotiationState>.broadcast();
        addTearDown(controller.close);
        whenListen(
          negotiationBloc,
          controller.stream,
          initialState: const NegotiationInitial(),
        );

        await tester.pumpWidget(_harness(_fakeThread()));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('trip-tile-select-inkwell')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm this trip'));
        await tester.pump();

        DonySnackbar.clearDedup();
        controller.add(
          const NegotiationError(
            ValidationException(
              'Some unrelated business error',
              code: 'some/other-code',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Some unrelated business error'), findsNothing);
        expect(
          find.text('Check the information you entered and try again.'),
          findsOneWidget,
        );
      },
    );
  });
}
