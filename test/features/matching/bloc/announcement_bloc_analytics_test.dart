import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';
import '../../../helpers/mock_analytics_backend.dart';

class _MockAnnouncementRepo extends Mock implements AnnouncementRepository {}

class _MockHive extends Mock implements HiveService {}

class _MockBox extends Mock implements Box<dynamic> {}

void main() {
  late _MockAnnouncementRepo repo;
  late MockAnalyticsBackend backend;
  late _MockHive hive;

  setUpAll(() {
    registerFallbackValue(const AddressData(label: 'dummy', lat: 0, lng: 0));
    registerFallbackValue(TransportMode.plane);
  });

  setUp(() {
    repo = _MockAnnouncementRepo();
    backend = MockAnalyticsBackend();
    hive = _MockHive();
    final box = _MockBox();
    when(() => hive.userPrefs).thenReturn(box);
    when(() => box.put(any(), any())).thenAnswer((_) async {});
    when(() => box.get(HiveService.kAnalyticsConsent)).thenReturn(true);
  });

  AnnouncementBloc makeBloc({bool enabled = true}) {
    final a = enabled
        ? makeEnabledAnalytics(backend)
        : makeDisabledAnalytics(backend);
    a.onConfigured();
    return AnnouncementBloc(repo, a);
  }

  AnnouncementModel fakeAnnouncement() => AnnouncementModel(
    id: 'ann1',
    travelerId: 'traveler1',
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    departureDate: DateTime(2024, 12),
    availableKg: 10.0,
    totalKg: 10.0,
    pricePerKg: 15.0,
    status: 'ACTIVE',
    createdAt: DateTime(2024, 11),
    updatedAt: DateTime(2024, 11),
  );

  const fakeAddress = AddressData(
    label: 'Paris CDG',
    lat: 48.8566,
    lng: 2.3522,
  );

  test(
    'announcement_created fires with corridor and metrics on success',
    () async {
      when(
        () => repo.createAnnouncement(
          idempotencyKey: any(named: 'idempotencyKey'),
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          departureDate: any(named: 'departureDate'),
          departureTime: any(named: 'departureTime'),
          arrivalTime: any(named: 'arrivalTime'),
          pickupAddress: any(named: 'pickupAddress'),
          deliveryAddress: any(named: 'deliveryAddress'),
          availableKg: any(named: 'availableKg'),
          pricePerKg: any(named: 'pricePerKg'),
          transportMode: any(named: 'transportMode'),
          description: any(named: 'description'),
          acceptedContentTypes: any(named: 'acceptedContentTypes'),
          refusedTypes: any(named: 'refusedTypes'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          capacityUnit: any(named: 'capacityUnit'),
          pricingMode: any(named: 'pricingMode'),
          handoverDeadline: any(named: 'handoverDeadline'),
        ),
      ).thenAnswer((_) async => fakeAnnouncement());

      final bloc = makeBloc();
      bloc.add(
        AnnouncementCreateRequested(
          idempotencyKey: 'cle-test-0001',
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          departureDate: DateTime(2024, 12),
          pickupAddress: fakeAddress,
          deliveryAddress: fakeAddress,
          availableKg: 10.0,
          pricePerKg: 15.0,
          transportMode: TransportMode.plane,
          handoverDeadline: DateTime(2026, 6, 14, 18),
        ),
      );
      await bloc.stream.firstWhere((s) => s is AnnouncementCreated);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(
          AnalyticsEvents.announcementCreated,
          any(
            that: allOf([
              containsPair('corridor', 'Paris→Dakar'),
              containsPair('available_kg', 10.0),
              containsPair('price_per_kg', 15.0),
              containsPair('is_draft', false),
              containsPair('from_ai', false),
              contains('currency'),
              contains('transport_mode'),
              contains('negotiable'),
              // Ancien formulaire : mesure inchangée, pas de `flow`.
              isNot(contains('flow')),
            ]),
          ),
        ),
      ).called(1);
    },
  );

  test(
    'announcement_created porte from_ai quand l’IA a rempli le trajet',
    () async {
      when(
        () => repo.createAnnouncement(
          idempotencyKey: any(named: 'idempotencyKey'),
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          departureDate: any(named: 'departureDate'),
          departureTime: any(named: 'departureTime'),
          arrivalTime: any(named: 'arrivalTime'),
          pickupAddress: any(named: 'pickupAddress'),
          deliveryAddress: any(named: 'deliveryAddress'),
          availableKg: any(named: 'availableKg'),
          pricePerKg: any(named: 'pricePerKg'),
          transportMode: any(named: 'transportMode'),
          description: any(named: 'description'),
          acceptedContentTypes: any(named: 'acceptedContentTypes'),
          refusedTypes: any(named: 'refusedTypes'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          capacityUnit: any(named: 'capacityUnit'),
          pricingMode: any(named: 'pricingMode'),
          handoverDeadline: any(named: 'handoverDeadline'),
        ),
      ).thenAnswer((_) async => fakeAnnouncement());

      final bloc = makeBloc();
      bloc.add(
        AnnouncementCreateRequested(
          idempotencyKey: 'cle-test-0001',
          departureCity: 'Paris',
          arrivalCity: 'Abidjan',
          departureDate: DateTime(2026, 11, 15),
          pickupAddress: fakeAddress,
          deliveryAddress: fakeAddress,
          availableKg: 23,
          pricePerKg: 10,
          transportMode: TransportMode.plane,
          handoverDeadline: DateTime(2026, 11, 14, 18),
          fromAi: true,
        ),
      );
      await bloc.stream.firstWhere((s) => s is AnnouncementCreated);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(
          AnalyticsEvents.announcementCreated,
          any(
            that: allOf([
              containsPair('corridor', 'Paris→Abidjan'),
              containsPair('available_kg', 23.0),
              containsPair('price_per_kg', 10.0),
              containsPair('is_draft', false),
              containsPair('from_ai', true),
              contains('currency'),
              contains('transport_mode'),
              contains('negotiable'),
            ]),
          ),
        ),
      ).called(1);
    },
  );

  test(
    'announcement_created porte flow: wizard pour le parcours en étapes',
    () async {
      when(
        () => repo.createAnnouncement(
          idempotencyKey: any(named: 'idempotencyKey'),
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          departureDate: any(named: 'departureDate'),
          departureTime: any(named: 'departureTime'),
          arrivalTime: any(named: 'arrivalTime'),
          pickupAddress: any(named: 'pickupAddress'),
          deliveryAddress: any(named: 'deliveryAddress'),
          availableKg: any(named: 'availableKg'),
          pricePerKg: any(named: 'pricePerKg'),
          transportMode: any(named: 'transportMode'),
          description: any(named: 'description'),
          acceptedContentTypes: any(named: 'acceptedContentTypes'),
          refusedTypes: any(named: 'refusedTypes'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          capacityUnit: any(named: 'capacityUnit'),
          pricingMode: any(named: 'pricingMode'),
          handoverDeadline: any(named: 'handoverDeadline'),
        ),
      ).thenAnswer((_) async => fakeAnnouncement());

      final bloc = makeBloc();
      bloc.add(
        AnnouncementCreateRequested(
          idempotencyKey: 'cle-test-0001',
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          departureDate: DateTime(2026, 11, 15),
          pickupAddress: fakeAddress,
          deliveryAddress: fakeAddress,
          availableKg: 23,
          pricePerKg: 10,
          transportMode: TransportMode.plane,
          handoverDeadline: DateTime(2026, 11, 14, 18),
          analyticsFlow: 'wizard',
        ),
      );
      await bloc.stream.firstWhere((s) => s is AnnouncementCreated);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(
          AnalyticsEvents.announcementCreated,
          any(that: containsPair('flow', 'wizard')),
        ),
      ).called(1);
    },
  );

  test('no event when analytics disabled', () async {
    when(
      () => repo.createAnnouncement(
        idempotencyKey: any(named: 'idempotencyKey'),
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        departureDate: any(named: 'departureDate'),
        departureTime: any(named: 'departureTime'),
        arrivalTime: any(named: 'arrivalTime'),
        pickupAddress: any(named: 'pickupAddress'),
        deliveryAddress: any(named: 'deliveryAddress'),
        availableKg: any(named: 'availableKg'),
        pricePerKg: any(named: 'pricePerKg'),
        transportMode: any(named: 'transportMode'),
        description: any(named: 'description'),
        acceptedContentTypes: any(named: 'acceptedContentTypes'),
        refusedTypes: any(named: 'refusedTypes'),
        acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
        capacityUnit: any(named: 'capacityUnit'),
        pricingMode: any(named: 'pricingMode'),
        handoverDeadline: any(named: 'handoverDeadline'),
      ),
    ).thenAnswer((_) async => fakeAnnouncement());

    final bloc = makeBloc(enabled: false);
    bloc.add(
      AnnouncementCreateRequested(
        idempotencyKey: 'cle-test-0001',
        departureCity: 'Paris',
        arrivalCity: 'Dakar',
        departureDate: DateTime(2024, 12),
        pickupAddress: fakeAddress,
        deliveryAddress: fakeAddress,
        availableKg: 10.0,
        pricePerKg: 15.0,
        transportMode: TransportMode.plane,
        handoverDeadline: DateTime(2026, 6, 14, 18),
      ),
    );
    await bloc.stream.firstWhere((s) => s is AnnouncementCreated);
    await Future<void>.delayed(Duration.zero);
    verifyNever(() => backend.capture(any(), any()));
  });

  // Brouillon publié et échecs : le tunnel « bloqué par le KYC, la limite de
  // brouillons ou l'offre PRO » était invisible.
  group('publication et échecs', () {
    test('brouillon publié : announcement_published', () async {
      when(
        () => repo.publishAnnouncement('ann1'),
      ).thenAnswer((_) async => fakeAnnouncement());

      final bloc = makeBloc();
      bloc.add(AnnouncementPublishRequested('ann1'));
      await bloc.stream.firstWhere((s) => s is AnnouncementPublished);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(
          AnalyticsEvents.announcementPublished,
          any(that: containsPair('announcement_id', 'ann1')),
        ),
      ).called(1);
    });

    test(
      'publication bloquée par le KYC : announcement_submit_failed',
      () async {
        when(
          () => repo.publishAnnouncement('ann1'),
        ).thenThrow(const ForbiddenException('KYC', 'kyc-not-verified'));

        final bloc = makeBloc();
        bloc.add(AnnouncementPublishRequested('ann1'));
        await bloc.stream.firstWhere((s) => s is AnnouncementKycRequired);
        await Future<void>.delayed(Duration.zero);

        verify(
          () => backend.capture(AnalyticsEvents.announcementSubmitFailed, {
            'action': 'publish',
            'error_code': 'kyc-not-verified',
          }),
        ).called(1);
        verifyNever(
          () => backend.capture(AnalyticsEvents.announcementPublished, any()),
        );
      },
    );
  });
}
