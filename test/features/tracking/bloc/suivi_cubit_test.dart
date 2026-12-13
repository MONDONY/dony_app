import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/shipment_filter_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/tracking/bloc/scan_hub_cubit.dart';
import 'package:dony/features/tracking/bloc/suivi_cubit.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/data/models/tracking_search_model.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBidRepo extends Mock implements BidRepository {}

class _MockTrackingRepo extends Mock implements TrackingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

BidModel _bid(
  String id,
  String status, {
  String announcementId = 'trip-a',
  String? from,
  String? to,
  String? instructions,
  String? number,
  String parcelKind = 'STANDARD',
}) => BidModel(
  id: id,
  announcementId: announcementId,
  senderId: 's',
  status: status,
  parcelKind: parcelKind,
  trackingNumber: number,
  departureCity: from,
  arrivalCity: to,
  arrivalInstructions: instructions,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

AnnouncementModel _trip(
  String id, {
  String from = 'Paris',
  String to = 'Dakar',
}) => AnnouncementModel(
  id: id,
  travelerId: 't',
  status: 'IN_PROGRESS',
  departureDate: DateTime(2026, 9, 26),
  departureCity: from,
  arrivalCity: to,
  availableKg: 10,
  totalKg: 20,
  pricePerKg: 5,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

ScanHubLoaded _hub({
  Map<String, List<BidModel>>? bidsByTrip,
  String selected = 'trip-a',
}) => ScanHubLoaded(
  trips: [
    _trip('trip-a'),
    _trip('trip-b', from: 'Lyon', to: 'Abidjan'),
  ],
  selectedTripId: selected,
  bidsByTrip:
      bidsByTrip ??
      {
        'trip-a': [
          _bid('own-accepted', 'ACCEPTED'),
          _bid('own-done', 'COMPLETED'),
          _bid('own-pending', 'PENDING'),
        ],
        'trip-b': [_bid('other', 'IN_TRANSIT', announcementId: 'trip-b')],
      },
  scanHistory: const [],
);

void main() {
  setUpAll(() => registerFallbackValue(<String>{}));

  late _MockBidRepo bidRepo;
  late _MockTrackingRepo trackingRepo;
  late _MockAnalytics analytics;
  late DateTime now;

  setUp(() {
    bidRepo = _MockBidRepo();
    trackingRepo = _MockTrackingRepo();
    analytics = _MockAnalytics();
    now = DateTime(2026, 9, 28, 12);
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(
      () => bidRepo.getMyBidsFiltered(
        statuses: any(named: 'statuses'),
        announcementId: any(named: 'announcementId'),
        maxPages: any(named: 'maxPages'),
      ),
    ).thenAnswer(
      (_) async => [
        _bid('ship-1', 'IN_TRANSIT', from: 'Paris', to: 'Dakar'),
        _bid('ship-old', 'COMPLETED'),
        _bid('ship-wait', 'PENDING'),
      ],
    );
  });

  SuiviCubit build() =>
      SuiviCubit(bidRepo, trackingRepo, analytics, now: () => now);

  test('suiviModeFromQuery', () {
    expect(suiviModeFromQuery('valider'), SuiviMode.valider);
    expect(suiviModeFromQuery('suivre'), SuiviMode.suivre);
    expect(suiviModeFromQuery('autre'), isNull);
    expect(suiviModeFromQuery(null), isNull);
  });

  group('start', () {
    blocTest<SuiviCubit, SuiviState>(
      'non voyageur : Suivre, envois en cours chargés (filtre kEnvoisEnCours)',
      build: build,
      act: (c) => c.start(canValidate: false),
      expect: () => [
        isA<SuiviState>()
            .having((s) => s.mode, 'mode', SuiviMode.suivre)
            .having((s) => s.canValidate, 'canValidate', false),
        isA<SuiviState>().having(
          (s) => s.shipmentsStatus,
          'status',
          SuiviLoadStatus.loading,
        ),
        isA<SuiviState>()
            .having((s) => s.shipmentsStatus, 'status', SuiviLoadStatus.loaded)
            .having((s) => s.shipments.map((b) => b.id), 'ids', ['ship-1']),
      ],
    );

    blocTest<SuiviCubit, SuiviState>(
      'voyageur sans mode demandé : le mode attend ses trajets',
      build: build,
      act: (c) => c.start(canValidate: true),
      expect: () => [
        isA<SuiviState>()
            .having((s) => s.mode, 'mode', isNull)
            .having((s) => s.canValidate, 'canValidate', true),
      ],
      verify: (_) => verifyNever(
        () => bidRepo.getMyBidsFiltered(
          statuses: any(named: 'statuses'),
          announcementId: any(named: 'announcementId'),
          maxPages: any(named: 'maxPages'),
        ),
      ),
    );

    blocTest<SuiviCubit, SuiviState>(
      'voyageur avec ?mode=suivre : Suivre tout de suite',
      build: build,
      act: (c) => c.start(canValidate: true, requested: SuiviMode.suivre),
      verify: (c) {
        expect(c.state.mode, SuiviMode.suivre);
        // Seuls les envois en cours sont demandés au serveur, pas l'historique.
        verify(
          () => bidRepo.getMyBidsFiltered(
            statuses: kEnvoisEnCours,
            announcementId: any(named: 'announcementId'),
            maxPages: any(named: 'maxPages'),
          ),
        ).called(1);
      },
    );

    blocTest<SuiviCubit, SuiviState>(
      'échec du chargement des envois → erreur, puis Réessayer',
      build: () {
        when(
          () => bidRepo.getMyBidsFiltered(
            statuses: any(named: 'statuses'),
            announcementId: any(named: 'announcementId'),
            maxPages: any(named: 'maxPages'),
          ),
        ).thenThrow(Exception('offline'));
        return build();
      },
      act: (c) async {
        c.start(canValidate: false);
        await Future<void>.delayed(Duration.zero);
        when(
          () => bidRepo.getMyBidsFiltered(
            statuses: any(named: 'statuses'),
            announcementId: any(named: 'announcementId'),
            maxPages: any(named: 'maxPages'),
          ),
        ).thenAnswer((_) async => []);
        await c.loadShipments();
      },
      verify: (c) {
        expect(c.state.shipmentsStatus, SuiviLoadStatus.loaded);
        expect(c.state.shipments, isEmpty);
      },
    );
  });

  group('resolveDefaultMode', () {
    SuiviCubit traveler() => build()..start(canValidate: true);

    test('colis à valider → Valider', () {
      final c = traveler()..resolveDefaultMode(_hub());
      expect(c.state.mode, SuiviMode.valider);
    });

    test('rien à valider → Suivre', () {
      final c = traveler()
        ..resolveDefaultMode(
          _hub(
            bidsByTrip: {
              'trip-a': [_bid('done', 'COMPLETED')],
            },
          ),
        );
      expect(c.state.mode, SuiviMode.suivre);
    });

    test('aucun trajet → Suivre ; erreur → Valider ; chargement → rien', () {
      expect(
        (traveler()..resolveDefaultMode(const ScanHubEmpty())).state.mode,
        SuiviMode.suivre,
      );
      expect(
        (traveler()..resolveDefaultMode(
              ScanHubError(unwrapDioError(Exception('offline'))),
            ))
            .state
            .mode,
        SuiviMode.valider,
      );
      expect(
        (traveler()..resolveDefaultMode(const ScanHubLoading())).state.mode,
        isNull,
      );
    });

    test('mode déjà fixé ou non voyageur : sans effet', () {
      final c = build()
        ..start(canValidate: true, requested: SuiviMode.suivre)
        ..resolveDefaultMode(_hub());
      expect(c.state.mode, SuiviMode.suivre);

      final sender = build()
        ..start(canValidate: false)
        ..resolveDefaultMode(_hub());
      expect(sender.state.mode, SuiviMode.suivre);
    });
  });

  group('resolveDefaultMode après un rechargement', () {
    SuiviCubit traveler() => build()..start(canValidate: true);
    final nothing = _hub(
      bidsByTrip: {
        'trip-a': [_bid('done', 'COMPLETED')],
      },
    );

    test('Suivre par défaut → Valider quand un colis apparaît', () {
      final c = traveler()..resolveDefaultMode(const ScanHubEmpty());
      expect(c.state.mode, SuiviMode.suivre);
      c.resolveDefaultMode(_hub());
      expect(c.state.mode, SuiviMode.valider);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.suiviModeChanged,
          properties: any(named: 'properties'),
        ),
      );
    });

    test('jamais de retour automatique en Suivre', () {
      final c = traveler()
        ..resolveDefaultMode(_hub())
        ..resolveDefaultMode(nothing)
        ..resolveDefaultMode(const ScanHubEmpty());
      expect(c.state.mode, SuiviMode.valider);
    });

    test('mode choisi, imposé ou suivi : plus de bascule', () {
      final chosen = traveler()
        ..resolveDefaultMode(_hub())
        ..selectMode(SuiviMode.suivre)
        ..resolveDefaultMode(_hub());
      expect(chosen.state.mode, SuiviMode.suivre);

      final requested = build()
        ..start(canValidate: true, requested: SuiviMode.suivre)
        ..resolveDefaultMode(_hub());
      expect(requested.state.mode, SuiviMode.suivre);

      final applied = traveler()
        ..resolveDefaultMode(nothing)
        ..applyRequestedMode(SuiviMode.valider)
        ..applyRequestedMode(SuiviMode.suivre)
        ..resolveDefaultMode(_hub());
      expect(applied.state.mode, SuiviMode.suivre);

      final followed = traveler()
        ..resolveDefaultMode(_hub())
        ..followParcel('x')
        ..releaseScan()
        ..resolveDefaultMode(_hub());
      expect(followed.state.mode, SuiviMode.suivre);
    });
  });

  group('refreshShipments', () {
    test(
      'rafraîchit Mes envois sans chargement, garde la liste en échec',
      () async {
        final c = build()..start(canValidate: false);
        await Future<void>.delayed(Duration.zero);
        expect(c.state.shipments.map((b) => b.id), ['ship-1']);

        when(
          () => bidRepo.getMyBidsFiltered(
            statuses: any(named: 'statuses'),
            announcementId: any(named: 'announcementId'),
            maxPages: any(named: 'maxPages'),
          ),
        ).thenAnswer(
          (_) async => [
            _bid('ship-1', 'IN_TRANSIT'),
            _bid('ship-2', 'HANDED_OVER'),
          ],
        );
        final states = <SuiviState>[];
        final sub = c.stream.listen(states.add);
        await c.refreshShipments();
        await Future<void>.delayed(Duration.zero);
        expect(states.single.shipmentsStatus, SuiviLoadStatus.loaded);
        expect(c.state.shipments.map((b) => b.id), ['ship-1', 'ship-2']);

        when(
          () => bidRepo.getMyBidsFiltered(
            statuses: any(named: 'statuses'),
            announcementId: any(named: 'announcementId'),
            maxPages: any(named: 'maxPages'),
          ),
        ).thenThrow(Exception('offline'));
        await c.refreshShipments();
        expect(c.state.shipments.map((b) => b.id), ['ship-1', 'ship-2']);
        expect(c.state.shipmentsStatus, SuiviLoadStatus.loaded);
        await sub.cancel();
      },
    );

    test('sans liste chargée : rien', () async {
      final c = build()..start(canValidate: true);
      await c.refreshShipments();
      verifyNever(
        () => bidRepo.getMyBidsFiltered(
          statuses: any(named: 'statuses'),
          announcementId: any(named: 'announcementId'),
          maxPages: any(named: 'maxPages'),
        ),
      );
    });

    test('réponse arrivée après la fermeture : ignorée', () async {
      final c = build()..start(canValidate: false);
      await c.close();
      await Future<void>.delayed(Duration.zero);
      expect(c.state.shipmentsStatus, SuiviLoadStatus.loading);
    });
  });

  group('selectMode / applyRequestedMode', () {
    test('selectMode trace suivi_mode_changed', () {
      final c = build()
        ..start(canValidate: true, requested: SuiviMode.valider)
        ..selectMode(SuiviMode.suivre);
      expect(c.state.mode, SuiviMode.suivre);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.suiviModeChanged,
          properties: {'mode': 'suivre'},
        ),
      ).called(1);
      // Même mode : rien de plus.
      c.selectMode(SuiviMode.suivre);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.suiviModeChanged,
          properties: {'mode': 'valider'},
        ),
      );
    });

    test('selectMode sans effet pour un non-voyageur', () {
      final c = build()
        ..start(canValidate: false)
        ..selectMode(SuiviMode.valider);
      expect(c.state.mode, SuiviMode.suivre);
    });

    test('applyRequestedMode bascule sans tracer', () {
      final c = build()
        ..start(canValidate: true, requested: SuiviMode.suivre)
        ..applyRequestedMode(SuiviMode.valider)
        ..applyRequestedMode(null);
      expect(c.state.mode, SuiviMode.valider);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.suiviModeChanged,
          properties: any(named: 'properties'),
        ),
      );
    });
  });

  group('magasinier (ScanHubStore)', () {
    test('QR en mode Suivre : toujours en lecture', () {
      final c = build()
        ..start(canValidate: true, requested: SuiviMode.suivre)
        ..onQrScanned('parcel-1', const ScanHubStore('s1'));
      expect(c.state.effect, isA<SuiviShowTimeline>());
    });

    test('mode par défaut : Valider', () {
      final c = build()
        ..start(canValidate: true)
        ..resolveDefaultMode(const ScanHubStore('s1'));
      expect(c.state.mode, SuiviMode.valider);
    });

    // T8 : le QR mène au passage du guichet (spec §6) ; la lecture seule
    // de T7 était provisoire (rapport T7, réserve 3).
    test('QR en mode Valider : passage au guichet cherché, outcome store', () {
      final c = build()
        ..start(canValidate: true, requested: SuiviMode.valider)
        ..onQrScanned('parcel-1', const ScanHubStore('s1'));
      final effect = c.state.effect;
      expect(effect, isA<SuiviStoreParcelScanned>());
      expect((effect! as SuiviStoreParcelScanned).bidId, 'parcel-1');
      expect(c.state.busy, isTrue);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.suiviQrScanned,
          properties: {'mode': 'valider', 'outcome': 'store'},
        ),
      ).called(1);
    });
  });

  group('onQrScanned en mode Valider', () {
    SuiviCubit validating() =>
        build()..start(canValidate: true, requested: SuiviMode.valider);

    void expectQrLogged(String outcome) => verify(
      () => analytics.logEvent(
        AnalyticsEvents.suiviQrScanned,
        properties: {'mode': 'valider', 'outcome': outcome},
      ),
    ).called(1);

    test('colis du trajet affiché → étape suivante', () {
      final c = validating()..onQrScanned('own-accepted', _hub());
      final effect = c.state.effect;
      expect(effect, isA<SuiviValidateStep>());
      expect((effect! as SuiviValidateStep).step, 'DEPART');
      expect(c.state.busy, isTrue);
      expectQrLogged('own_trip');
    });

    test('colis du trajet déjà livré → toutes les étapes faites', () {
      final c = validating()..onQrScanned('own-done', _hub());
      expect(c.state.effect, isA<SuiviStepsAllDone>());
      expectQrLogged('own_trip');
    });

    test('colis sur un autre trajet chargé', () {
      final c = validating()..onQrScanned('other', _hub());
      final effect = c.state.effect! as SuiviParcelOnOtherTrip;
      expect(effect.trip.id, 'trip-b');
      expect(effect.bid.id, 'other');
      expectQrLogged('other_trip');
    });

    test('colis inconnu (ou non confirmé) → suivre seulement', () {
      final c = validating()..onQrScanned('own-pending', _hub());
      expect(c.state.effect, isA<SuiviParcelUnknown>());
      expectQrLogged('unknown');
    });

    test('anti-rafale : ignoré pendant un traitement', () {
      final c = validating()..onQrScanned('own-accepted', _hub());
      final id = c.state.effectId;
      c.onQrScanned('other', _hub());
      expect(c.state.effectId, id);
    });

    test('même colis juste après la fermeture : ignoré, puis accepté', () {
      final c = validating()
        ..onQrScanned('own-accepted', _hub())
        ..releaseScan();
      expect(c.state.busy, isFalse);
      final id = c.state.effectId;

      c.onQrScanned('own-accepted', _hub());
      expect(c.state.effectId, id);

      // Un autre colis passe tout de suite.
      c.onQrScanned('own-done', _hub());
      expect(c.state.effectId, id + 1);
      c.releaseScan();

      now = now.add(SuiviCubit.rescanCooldown);
      c.onQrScanned('own-done', _hub());
      expect(c.state.effectId, id + 2);
    });
  });

  group('suivre un colis', () {
    test('QR en mode Suivre → parcours en lecture seule', () async {
      final c = build()..start(canValidate: false);
      await Future<void>.delayed(Duration.zero);
      c.onQrScanned('ship-1', null);
      final effect = c.state.effect! as SuiviShowTimeline;
      expect(effect.bidId, 'ship-1');
      expect((effect.departureCity, effect.arrivalCity), ('Paris', 'Dakar'));
      // Colis lu par QR : pas de « Voir le colis », même s'il est connu.
      expect(effect.source, 'qr');
      expect(effect.fromMyShipments, isFalse);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.suiviQrScanned,
          properties: {'mode': 'suivre', 'outcome': 'unknown'},
        ),
      ).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.suiviTrackSubmitted,
          properties: {'source': 'qr'},
        ),
      ).called(1);
    });

    test('QR d\'un colis du voyageur en mode Suivre : villes du trajet', () {
      final c = build()
        ..start(canValidate: true, requested: SuiviMode.suivre)
        ..onQrScanned('other', _hub());
      final effect = c.state.effect! as SuiviShowTimeline;
      expect((effect.departureCity, effect.arrivalCity), ('Lyon', 'Abidjan'));
    });

    test('QR inconnu : pas de trajet', () {
      final c = build()
        ..start(canValidate: true, requested: SuiviMode.suivre)
        ..onQrScanned('nowhere', _hub());
      final effect = c.state.effect! as SuiviShowTimeline;
      expect(effect.departureCity, isNull);
      expect(effect.arrivalCity, isNull);
    });

    test('followParcel bascule en Suivre et ouvre le parcours', () {
      final c = build()
        ..start(canValidate: true, requested: SuiviMode.valider)
        ..onQrScanned('nowhere', _hub())
        ..followParcel('nowhere');
      expect(c.state.mode, SuiviMode.suivre);
      expect(c.state.effect, isA<SuiviShowTimeline>());
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.suiviModeChanged,
          properties: {'mode': 'suivre'},
        ),
      ).called(1);
    });

    test('trackShipment → parcours, source my_shipments', () async {
      final c = build()..start(canValidate: false);
      await Future<void>.delayed(Duration.zero);
      final shipment = c.state.shipments.single;
      c.trackShipment(shipment);
      final effect = c.state.effect! as SuiviShowTimeline;
      expect(effect.bidId, 'ship-1');
      // L'effet porte le colis pour « Voir le colis » (FLUTTER-7Z).
      expect(effect.bid, same(shipment));
      expect(effect.source, 'my_shipments');
      expect(effect.fromMyShipments, isTrue);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.suiviTrackSubmitted,
          properties: {'source': 'my_shipments'},
        ),
      ).called(1);
      // Occupé : un second tap est ignoré.
      final id = c.state.effectId;
      c.trackShipment(c.state.shipments.single);
      expect(c.state.effectId, id);
    });

    test('trackNumber trouve le colis et ouvre son parcours', () async {
      when(() => trackingRepo.searchByTrackingNumber('DON-ABC123')).thenAnswer(
        (_) async => const TrackingSearchModel(
          trackingNumber: 'DON-ABC123',
          bidId: 'bid-9',
          departureCity: 'Marseille',
          arrivalCity: 'Bamako',
          currentStep: 'IN_TRANSIT',
          stepLabel: 'En transit',
          paymentStatus: 'ESCROWED',
          arrivalInstructions: 'Gare routière',
        ),
      );
      final c = build()..start(canValidate: false);
      await c.trackNumber('  don-abc123 ');
      final effect = c.state.effect! as SuiviShowTimeline;
      expect(effect.bidId, 'bid-9');
      expect(
        (effect.departureCity, effect.arrivalCity),
        ('Marseille', 'Bamako'),
      );
      expect(effect.arrivalInstructions, 'Gare routière');
      // Colis d'un tiers retrouvé par numéro : rien à ouvrir.
      expect(effect.bid, isNull);
      expect(effect.source, 'number');
      expect(effect.fromMyShipments, isFalse);
      expect(c.state.searchStatus, SuiviLoadStatus.idle);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.suiviTrackSubmitted,
          properties: {'source': 'number'},
        ),
      ).called(1);
    });

    test(
      'trackRequestedNumber : numéro de l URL suivi, absent = rien',
      () async {
        when(
          () => trackingRepo.searchByTrackingNumber('DON-XY1234'),
        ).thenAnswer(
          (_) async => const TrackingSearchModel(
            trackingNumber: 'DON-XY1234',
            bidId: 'bid-1',
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            currentStep: 'IN_TRANSIT',
            stepLabel: 'En transit',
            paymentStatus: 'ESCROWED',
          ),
        );
        final c = build()
          ..start(canValidate: false)
          ..trackRequestedNumber(null)
          ..trackRequestedNumber('  ');
        verifyNever(() => trackingRepo.searchByTrackingNumber(any()));
        c.trackRequestedNumber('DON-XY1234');
        await pumpEventQueue();
        expect((c.state.effect! as SuiviShowTimeline).bidId, 'bid-1');
      },
    );

    test('trackNumber : numéro introuvable → erreur, vide → rien', () async {
      when(
        () => trackingRepo.searchByTrackingNumber(any()),
      ).thenThrow(Exception('404'));
      final c = build()..start(canValidate: false);
      await c.trackNumber('   ');
      verifyNever(() => trackingRepo.searchByTrackingNumber(any()));

      await c.trackNumber('DON-NOPE');
      expect(c.state.searchStatus, SuiviLoadStatus.error);
      expect(c.state.searchError, isNotNull);
      expect(c.state.busy, isFalse);
    });

    group('numéro DON inconnu (404) : proposition « Ajouter à mes colis »', () {
      DioException notFound() => DioException(
        requestOptions: RequestOptions(path: '/tracking/search'),
        error: const NotFoundException(),
        type: DioExceptionType.badResponse,
      );

      test('404 sur un numéro DON : effet SuiviOfferExternalClaim', () async {
        when(
          () => trackingRepo.searchByTrackingNumber('DON-77B1MN3P'),
        ).thenThrow(notFound());
        final c = build()..start(canValidate: false);
        await c.trackNumber(' don-77b1mn3p ');
        final effect = c.state.effect;
        expect(effect, isA<SuiviOfferExternalClaim>());
        expect((effect! as SuiviOfferExternalClaim).number, 'DON-77B1MN3P');
        // Ni erreur affichée ni écran occupé : la proposition suffit.
        expect(c.state.searchStatus, SuiviLoadStatus.idle);
        expect(c.state.searchError, isNull);
        expect(c.state.busy, isFalse);
      });

      test('numéro avec espace (« don 77b1mn3p ») : proposé aussi', () async {
        when(
          () => trackingRepo.searchByTrackingNumber('DON 77B1MN3P'),
        ).thenThrow(notFound());
        final c = build()..start(canValidate: false);
        await c.trackNumber('don 77b1mn3p');
        expect(c.state.effect, isA<SuiviOfferExternalClaim>());
      });

      test('404 sur un texte qui n\'est pas un numéro DON : erreur', () async {
        when(
          () => trackingRepo.searchByTrackingNumber('ABC123'),
        ).thenThrow(notFound());
        final c = build()..start(canValidate: false);
        await c.trackNumber('abc123');
        expect(c.state.effect, isNull);
        expect(c.state.searchStatus, SuiviLoadStatus.error);
        expect(c.state.searchError, isA<NotFoundException>());
      });

      test(
        '403 (colis d\'autrui) : le message actuel, pas de proposition',
        () async {
          when(
            () => trackingRepo.searchByTrackingNumber('DON-77B1MN3P'),
          ).thenThrow(
            DioException(
              requestOptions: RequestOptions(path: '/tracking/search'),
              error: const ForbiddenException('interdit'),
              type: DioExceptionType.badResponse,
            ),
          );
          final c = build()..start(canValidate: false);
          await c.trackNumber('DON-77B1MN3P');
          expect(c.state.effect, isNull);
          expect(c.state.searchError, isA<ForbiddenException>());
        },
      );

      test('numéro trouvé : comportement actuel (parcours)', () async {
        when(
          () => trackingRepo.searchByTrackingNumber('DON-77B1MN3P'),
        ).thenAnswer(
          (_) async => const TrackingSearchModel(
            trackingNumber: 'DON-77B1MN3P',
            bidId: 'bid-9',
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            currentStep: 'IN_TRANSIT',
            stepLabel: 'En transit',
            paymentStatus: 'ESCROWED',
          ),
        );
        final c = build()..start(canValidate: false);
        await c.trackNumber('DON-77B1MN3P');
        expect(c.state.effect, isA<SuiviShowTimeline>());
      });

      test('la mesure de la recherche part, sans le numéro', () async {
        when(
          () => trackingRepo.searchByTrackingNumber('DON-77B1MN3P'),
        ).thenThrow(notFound());
        final c = build()..start(canValidate: false);
        await c.trackNumber('DON-77B1MN3P');
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.suiviTrackSubmitted,
            properties: {'source': 'number'},
          ),
        ).called(1);
      });
    });

    test('traitement en cours : scans ignorés jusqu\'à releaseScan', () {
      final c = build()
        ..start(canValidate: true, requested: SuiviMode.valider)
        ..onQrScanned('own-accepted', _hub());
      final id = c.state.effectId;
      c.onQrScanned('own-done', _hub());
      expect(c.state.effectId, id);
      c.releaseScan();
      expect(c.state.busy, isFalse);
    });
  });

  group('checkTrackingNumber (numéro saisi à la remise)', () {
    TrackingSearchModel found(String bidId) => TrackingSearchModel(
      trackingNumber: 'DON-AB23CD45',
      bidId: bidId,
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      currentStep: 'ACCEPTED',
      stepLabel: 'Accepté',
      paymentStatus: 'PAID',
    );

    test('le numéro est celui du colis → ok', () async {
      when(
        () => trackingRepo.searchByTrackingNumber('DON-AB23CD45'),
      ).thenAnswer((_) async => found('bid-1'));
      expect(
        await build().checkTrackingNumber('bid-1', 'DON-AB23CD45'),
        TrackingNumberCheck.ok,
      );
    });

    test('le numéro est celui d\'un autre colis → refusé', () async {
      when(
        () => trackingRepo.searchByTrackingNumber('DON-AB23CD45'),
      ).thenAnswer((_) async => found('bid-2'));
      expect(
        await build().checkTrackingNumber('bid-1', 'DON-AB23CD45'),
        TrackingNumberCheck.wrong,
      );
    });

    test('numéro inconnu (404) ou colis d\'autrui (403) → refusé', () async {
      // L'intercepteur range l'erreur métier dans DioException.error.
      for (final error in <AppException>[
        const NotFoundException(),
        const ForbiddenException('interdit'),
      ]) {
        when(
          () => trackingRepo.searchByTrackingNumber('DON-AB23CD45'),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/tracking/search'),
            error: error,
            type: DioExceptionType.badResponse,
          ),
        );
        expect(
          await build().checkTrackingNumber('bid-1', 'DON-AB23CD45'),
          TrackingNumberCheck.wrong,
          reason: '${error.runtimeType}',
        );
      }
    });

    test('réseau coupé → non vérifié, le serveur tranchera', () async {
      when(() => trackingRepo.searchByTrackingNumber('DON-AB23CD45')).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/tracking/search'),
          type: DioExceptionType.connectionError,
        ),
      );
      expect(
        await build().checkTrackingNumber('bid-1', 'DON-AB23CD45'),
        TrackingNumberCheck.unverified,
      );
    });
  });

  group('achat en ligne : la remise passe par sa réception', () {
    ScanHubLoaded hub() => _hub(
      bidsByTrip: {
        'trip-a': [
          _bid('shop', 'ACCEPTED', parcelKind: 'SHOPPING', number: 'DON-SHO1'),
          _bid('shop-received', 'HANDED_OVER', parcelKind: 'SHOPPING'),
          _bid('std', 'ACCEPTED', number: 'DON-STD1'),
        ],
      },
    );
    SuiviCubit validating() =>
        build()..start(canValidate: true, requested: SuiviMode.valider);

    test('QR d\'un achat en ligne pas encore reçu : jamais de scan Départ', () {
      final c = validating()..onQrScanned('shop', hub());
      final effect = c.state.effect;
      expect(effect, isA<SuiviShoppingReceptionOnly>());
      expect((effect! as SuiviShoppingReceptionOnly).bid.id, 'shop');
      expect(c.state.busy, isTrue);
    });

    for (final forced in ['DEPART', 'TRANSIT', 'ARRIVEE']) {
      test('étape forcée $forced : refusée aussi, sans scan', () {
        final c = validating()
          ..forceStep(forced)
          ..onQrScanned('shop', hub());
        expect(c.state.effect, isA<SuiviShoppingReceptionOnly>());
      });
    }

    test('numéro saisi : refusé sans appel réseau', () async {
      final c = validating();
      await c.validateNumber('don-sho1', hub());
      expect(c.state.effect, isA<SuiviShoppingReceptionOnly>());
      verifyNever(() => trackingRepo.searchByTrackingNumber(any()));
    });

    test('bouton d\'une ligne : jamais de Départ pour un achat en ligne', () {
      final c = validating()
        ..validateParcel(
          _bid('shop', 'ACCEPTED', parcelKind: 'SHOPPING'),
          'DEPART',
        );
      expect(c.state.effect, isA<SuiviShoppingReceptionOnly>());
    });

    test('achat en ligne reçu : sa remise au destinataire se valide', () {
      final c = validating()..onQrScanned('shop-received', hub());
      expect((c.state.effect! as SuiviValidateStep).step, 'ARRIVEE');
    });

    test('colis ordinaire du même trajet : Départ, comme avant', () async {
      final c = validating()..onQrScanned('std', hub());
      expect((c.state.effect! as SuiviValidateStep).step, 'DEPART');
      c.releaseScan();
      final n = validating();
      await n.validateNumber('DON-STD1', hub());
      expect((n.state.effect! as SuiviValidateStep).step, 'DEPART');
    });
  });

  group('validation rapide (QR)', () {
    ScanHubLoaded hub() => _hub(
      bidsByTrip: {
        'trip-a': [
          _bid('handed', 'HANDED_OVER'),
          _bid('accepted', 'ACCEPTED'),
          _bid('transit', 'IN_TRANSIT'),
        ],
      },
    );
    SuiviCubit validating() =>
        build()..start(canValidate: true, requested: SuiviMode.valider);

    test('colis remis : la remise, jamais le transit automatique', () {
      final c = validating()..onQrScanned('handed', hub());
      expect((c.state.effect! as SuiviValidateStep).step, 'ARRIVEE');
    });

    test('transit forcé lu par QR : sans photo, puis automatique', () {
      final c = validating()..forceStep('TRANSIT');
      expect(c.state.forcedStep, 'TRANSIT');
      c.onQrScanned('handed', hub());
      final effect = c.state.effect! as SuiviValidateStep;
      expect(effect.step, 'TRANSIT');
      expect(effect.method, ScanMethod.qr);
      expect(effect.photoRequired, isFalse);
      expect(c.state.forcedStep, isNull);
    });

    test('transit forcé : départ manquant ou transit déjà fait', () {
      final c = validating()
        ..forceStep('TRANSIT')
        ..onQrScanned('accepted', hub());
      expect(c.state.effect, isA<SuiviStepNeedsDepart>());
      // Pas consommé : le transit reste forcé pour le colis suivant.
      expect(c.state.forcedStep, 'TRANSIT');
      c
        ..releaseScan()
        ..onQrScanned('transit', hub());
      expect(c.state.effect, isA<SuiviStepAlreadyDone>());
      c.clearForcedStep();
      expect(c.state.forcedStep, isNull);
      final id = c.state.effectId;
      c.clearForcedStep();
      expect(c.state.effectId, id);
    });

    test(
      'transit forcé sur un colis ARRIVED → trajet déjà arrivé (FLUTTER-D6)',
      () {
        final arrivedHub = _hub(
          bidsByTrip: {
            'trip-a': [_bid('arrived', 'ARRIVED')],
          },
        );
        final c = validating()
          ..forceStep('TRANSIT')
          ..onQrScanned('arrived', arrivedHub);
        final effect = c.state.effect! as SuiviStepTripArrived;
        expect(effect.bid.id, 'arrived');
        // Rien n'est parti au serveur : l'étape forcée reste à consommer.
        expect(c.state.forcedStep, 'TRANSIT');
      },
    );

    test('départ forcé : départ du colis, déjà fait → message', () {
      final c = validating()
        ..forceStep('DEPART')
        ..onQrScanned('handed', hub());
      final done = c.state.effect! as SuiviStepAlreadyDone;
      expect((done.bid.id, done.step), ('handed', 'DEPART'));
      expect(c.state.forcedStep, 'DEPART');
      c
        ..releaseScan()
        ..onQrScanned('accepted', hub());
      final effect = c.state.effect! as SuiviValidateStep;
      expect(effect.step, 'DEPART');
      expect(effect.photoRequired, isTrue);
      expect(effect.confirmNumber, isFalse);
      expect(c.state.forcedStep, isNull);
    });

    test('arrivée forcée : remise, ou départ manquant', () {
      final c = validating()
        ..forceStep('ARRIVEE')
        ..onQrScanned('accepted', hub());
      expect(c.state.effect, isA<SuiviStepNeedsDepart>());
      expect(c.state.forcedStep, 'ARRIVEE');
      c
        ..releaseScan()
        ..onQrScanned('transit', hub());
      final effect = c.state.effect! as SuiviValidateStep;
      expect(effect.step, 'ARRIVEE');
      expect(c.state.forcedStep, isNull);
    });

    test('DEPART et ARRIVEE : photo exigée', () {
      final c = validating()..onQrScanned('accepted', hub());
      expect((c.state.effect! as SuiviValidateStep).photoRequired, isTrue);
      c
        ..releaseScan()
        ..onQrScanned('transit', hub());
      final arrival = c.state.effect! as SuiviValidateStep;
      expect(arrival.step, 'ARRIVEE');
      expect(arrival.photoRequired, isTrue);
    });

    test('validation déjà en attente pour ce colis', () {
      final c = validating()
        ..onQrScanned('handed', hub(), pendingBidIds: {'handed'});
      expect(c.state.effect, isA<SuiviStepPending>());
      expect((c.state.effect! as SuiviStepPending).bid.id, 'handed');
    });
  });

  group('validateParcel (bouton d\'une ligne colis)', () {
    SuiviCubit validating() =>
        build()..start(canValidate: true, requested: SuiviMode.valider);

    test('étape de la ligne, provenance MANUAL, sans récapitulatif', () {
      final c = validating()..forceStep('TRANSIT');
      c.validateParcel(_bid('b', 'ACCEPTED'), 'DEPART');
      final effect = c.state.effect! as SuiviValidateStep;
      expect((effect.bid.id, effect.step), ('b', 'DEPART'));
      expect(effect.method, ScanMethod.manual);
      expect(effect.confirmNumber, isFalse);
      expect(effect.photoRequired, isTrue);
      expect(c.state.busy, isTrue);
      // L'étape forcée attend toujours le prochain colis scanné ou saisi.
      expect(c.state.forcedStep, 'TRANSIT');
    });

    test('déjà en attente → message ; traitement en cours → rien', () {
      final c = validating()
        ..validateParcel(_bid('b', 'ACCEPTED'), 'DEPART', pendingBidIds: {'b'});
      expect(c.state.effect, isA<SuiviStepPending>());
      final id = c.state.effectId;
      c.validateParcel(_bid('c', 'ACCEPTED'), 'DEPART');
      expect(c.state.effectId, id);
    });
  });

  group('validateNumber', () {
    ScanHubLoaded hub() => _hub(
      bidsByTrip: {
        'trip-a': [
          _bid('handed', 'HANDED_OVER', number: 'DON-HAN001'),
          _bid('done', 'COMPLETED', number: 'DON-DON002'),
        ],
        'trip-b': [
          _bid('lyon', 'ACCEPTED', announcementId: 'trip-b', number: 'DON-LYO'),
        ],
      },
    );
    SuiviCubit validating() =>
        build()..start(canValidate: true, requested: SuiviMode.valider);

    TrackingSearchModel found(String bidId) => TrackingSearchModel(
      trackingNumber: 'DON-X',
      bidId: bidId,
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      currentStep: 'IN_TRANSIT',
      stepLabel: 'En transit',
      paymentStatus: 'ESCROWED',
    );

    test('colis du trajet affiché, retrouvé sans appel réseau', () async {
      final c = validating();
      await c.validateNumber('  don-han001 ', hub());
      final effect = c.state.effect! as SuiviValidateStep;
      expect(effect.bid.id, 'handed');
      expect(effect.step, 'ARRIVEE');
      expect(effect.method, ScanMethod.manual);
      expect(effect.confirmNumber, isTrue);
      expect(c.state.busy, isTrue);
      expect(c.state.numberStatus, SuiviLoadStatus.idle);
      verifyNever(() => trackingRepo.searchByTrackingNumber(any()));
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.suiviQrScanned,
          properties: any(named: 'properties'),
        ),
      );
    });

    test('transit forcé par numéro : photo obligatoire', () async {
      final c = validating()..forceStep('TRANSIT');
      await c.validateNumber('DON-HAN001', hub());
      final effect = c.state.effect! as SuiviValidateStep;
      expect(effect.step, 'TRANSIT');
      // Sans QR, la photo est obligatoire même pour le transit.
      expect(effect.photoRequired, isTrue);
      expect(c.state.forcedStep, isNull);
    });

    test('colis déjà livré, ou déjà en attente', () async {
      final c = validating();
      await c.validateNumber('DON-DON002', hub());
      expect(c.state.effect, isA<SuiviStepsAllDone>());
      c.releaseScan();
      await c.validateNumber('DON-HAN001', hub(), pendingBidIds: {'handed'});
      expect(c.state.effect, isA<SuiviStepPending>());
    });

    test('colis d\'un autre trajet chargé', () async {
      final c = validating();
      await c.validateNumber('DON-LYO', hub());
      expect((c.state.effect! as SuiviParcelOnOtherTrip).trip.id, 'trip-b');
    });

    test('trouvé par le back sur le trajet affiché', () async {
      when(
        () => trackingRepo.searchByTrackingNumber('DON-ZZZ'),
      ).thenAnswer((_) async => found('handed'));
      final c = validating();
      final states = <SuiviState>[];
      final sub = c.stream.listen(states.add);
      await c.validateNumber('DON-ZZZ', hub());
      await sub.cancel();
      expect(states.first.numberStatus, SuiviLoadStatus.loading);
      expect((c.state.effect! as SuiviValidateStep).bid.id, 'handed');
    });

    test('colis d\'un autre voyageur → suivre seulement', () async {
      when(
        () => trackingRepo.searchByTrackingNumber('DON-ZZZ'),
      ).thenAnswer((_) async => found('ailleurs'));
      final c = validating();
      await c.validateNumber('DON-ZZZ', hub());
      expect((c.state.effect! as SuiviParcelUnknown).bidId, 'ailleurs');
      expect(c.state.numberStatus, SuiviLoadStatus.idle);
    });

    test('403 : erreur gardée pour le message dédié', () async {
      when(
        () => trackingRepo.searchByTrackingNumber('DON-ZZZ'),
      ).thenThrow(const ForbiddenException());
      final c = validating();
      await c.validateNumber('DON-ZZZ', hub());
      expect(c.state.numberStatus, SuiviLoadStatus.error);
      expect(c.state.numberError, isA<ForbiddenException>());
      expect(c.state.busy, isFalse);
      expect(c.state.effect, isNull);
    });

    test('vide, trajets non chargés ou traitement en cours : rien', () async {
      final c = validating();
      await c.validateNumber('   ', hub());
      await c.validateNumber('DON-HAN001', const ScanHubLoading());
      expect(c.state.effect, isNull);
      c.onQrScanned('handed', hub());
      final id = c.state.effectId;
      await c.validateNumber('DON-HAN001', hub());
      expect(c.state.effectId, id);
    });
  });

  // ── Segment Envois / Réceptions du mode Suivre (FLUTTER-GQ) ───────────────
  group('segment Envois / Réceptions', () {
    void stubShipments(List<BidModel> bids) => when(
      () => bidRepo.getMyBidsFiltered(
        statuses: any(named: 'statuses'),
        announcementId: any(named: 'announcementId'),
        maxPages: any(named: 'maxPages'),
      ),
    ).thenAnswer((_) async => bids);

    test('par défaut : Envois affiché, segment non tranché', () {
      final c = build();
      expect(c.state.trackSegment, isNull);
      expect(c.state.visibleSegment, SuiviTrackSegment.envois);
      expect(c.state.receptionsCount, isNull);
    });

    test('attend les deux listes avant de trancher', () async {
      final c = build();
      c.updateReceptionsCount(2);
      expect(c.state.trackSegment, isNull);
      expect(c.state.receptionsCount, 2);
      await c.loadShipments();
      expect(c.state.trackSegment, SuiviTrackSegment.envois);
    });

    test('envois et réceptions → Envois', () async {
      final c = build();
      await c.loadShipments();
      c.updateReceptionsCount(3);
      expect(c.state.trackSegment, SuiviTrackSegment.envois);
    });

    test('réceptions seules → Réceptions', () async {
      stubShipments([_bid('old', 'COMPLETED')]);
      final c = build();
      await c.loadShipments();
      expect(c.state.shipments, isEmpty);
      c.updateReceptionsCount(1);
      expect(c.state.trackSegment, SuiviTrackSegment.receptions);
    });

    test('ni l\'un ni l\'autre → Envois', () async {
      stubShipments(const []);
      final c = build();
      c.updateReceptionsCount(0);
      await c.loadShipments();
      expect(c.state.trackSegment, SuiviTrackSegment.envois);
    });

    test('échec des envois + réceptions → Réceptions', () async {
      when(
        () => bidRepo.getMyBidsFiltered(
          statuses: any(named: 'statuses'),
          announcementId: any(named: 'announcementId'),
          maxPages: any(named: 'maxPages'),
        ),
      ).thenThrow(Exception('offline'));
      final c = build();
      c.updateReceptionsCount(2);
      await c.loadShipments();
      expect(c.state.shipmentsStatus, SuiviLoadStatus.error);
      expect(c.state.trackSegment, SuiviTrackSegment.receptions);
    });

    test('défaut tranché : ne saute plus quand les listes changent', () async {
      final c = build();
      await c.loadShipments();
      c.updateReceptionsCount(0);
      expect(c.state.trackSegment, SuiviTrackSegment.envois);

      stubShipments(const []);
      await c.refreshShipments();
      c.updateReceptionsCount(4);
      expect(c.state.shipments, isEmpty);
      expect(c.state.trackSegment, SuiviTrackSegment.envois);
      expect(c.state.receptionsCount, 4);
    });

    test('choix de l\'utilisateur : gardé, analytics émis une fois', () async {
      final c = build();
      c.selectSegment(SuiviTrackSegment.receptions);
      expect(c.state.trackSegment, SuiviTrackSegment.receptions);

      // Les listes arrivent ensuite : le défaut ne réécrit pas le choix.
      await c.loadShipments();
      c.updateReceptionsCount(0);
      expect(c.state.trackSegment, SuiviTrackSegment.receptions);

      c.selectSegment(SuiviTrackSegment.receptions);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.suiviSegmentChanged,
          properties: {'segment': 'receptions'},
        ),
      ).called(1);
    });

    test('segment par défaut : aucun événement analytics', () async {
      final c = build();
      await c.loadShipments();
      c.updateReceptionsCount(1);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.suiviSegmentChanged,
          properties: any(named: 'properties'),
        ),
      );
    });

    // YADONY-FLUTTER-PROD-12 : bandeau « Un colis vous attend » de l'accueil.
    test('suiviSegmentFromQuery', () {
      expect(suiviSegmentFromQuery('receptions'), SuiviTrackSegment.receptions);
      expect(suiviSegmentFromQuery('envois'), SuiviTrackSegment.envois);
      expect(suiviSegmentFromQuery('autre'), isNull);
      expect(suiviSegmentFromQuery(null), isNull);
    });

    test('segment imposé par l\'URL : Suivre, gardé, sans analytics', () async {
      final c = build()
        ..start(canValidate: true)
        ..applyRequestedSegment(SuiviTrackSegment.receptions);
      expect(c.state.mode, SuiviMode.suivre);
      expect(c.state.trackSegment, SuiviTrackSegment.receptions);

      // Des envois existent : le défaut ne réécrit pas le segment demandé.
      await c.loadShipments();
      c.updateReceptionsCount(1);
      expect(c.state.trackSegment, SuiviTrackSegment.receptions);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.suiviSegmentChanged,
          properties: any(named: 'properties'),
        ),
      );
    });

    test('segment absent : rien ne change', () {
      final c = build()..applyRequestedSegment(null);
      expect(c.state.trackSegment, isNull);
    });
  });
}
