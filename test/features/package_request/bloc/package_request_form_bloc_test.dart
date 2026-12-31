import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/pricing/commission_grid_store.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/package_request/bloc/package_request_form_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_form_event.dart';
import 'package:dony/features/package_request/bloc/package_request_form_state.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/models/package_request_duplicate.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/data/models/trip_city_gap.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/commission_grid_test_doubles.dart';
import '../../../helpers/mock_analytics_backend.dart';

class MockRepo extends Mock implements PackageRequestRepository {}

PackageRequestFormBloc makeBloc(MockRepo repo) => PackageRequestFormBloc(
  repo,
  analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
);

void main() {
  test('nouvelle demande : espèces et carte cochées au départ', () {
    expect(const PackageRequestFormState().acceptedPaymentMethods, {
      PaymentMethod.stripe,
      PaymentMethod.cash,
    });
    expect(kDefaultPackageRequestPaymentMethods, {
      PaymentMethod.stripe,
      PaymentMethod.cash,
    });
  });

  // Épingle le taux de commission : ces tests assertent des montants
  // calculés à 12 % (indépendants du défaut kDonyCommissionRateDefault).
  setUpAll(() => setDonyCommissionRate(0.12));
  tearDownAll(() => setDonyCommissionRate(kDonyCommissionRateDefault));

  late MockRepo repo;

  setUpAll(() {
    registerFallbackValue(ParcelSize.small);
    registerFallbackValue(kNoCityCountries);
    registerFallbackValue(TransportMode.plane);
  });

  setUp(() => repo = MockRepo());

  final fakeRequest = PackageRequest(
    id: 'r-1',
    senderId: 's-1',
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    desiredDate: DateTime(2026, 6, 15),
    dateToleranceDays: 2,
    weightKg: 5,
    parcelSize: ParcelSize.small,
    transportMode: TransportMode.plane,
    categories: const ['Vêtements'],
    status: PackageRequestStatus.open,
    createdAt: DateTime(2026, 5, 10),
  );

  final fakeDraftRequest = PackageRequest(
    id: 'r-1',
    senderId: 's-1',
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    desiredDate: DateTime(2026, 6, 15),
    dateToleranceDays: 2,
    weightKg: 5,
    parcelSize: ParcelSize.small,
    transportMode: TransportMode.plane,
    categories: const ['Vêtements'],
    status: PackageRequestStatus.draft,
    createdAt: DateTime(2026, 5, 10),
  );

  test('copyWith : une ville changée sans pays efface l\'ancien pays', () {
    const state = PackageRequestFormState(
      departureCity: 'Saint-Denis',
      arrivalCity: 'Dakar',
      countries: (departure: 'FR', arrival: 'SN'),
    );
    // L'assistant IA pose des noms de ville, sans pays.
    expect(state.copyWith(departureCity: 'Montréal').countries, (
      departure: null,
      arrival: 'SN',
    ));
    expect(
      state.copyWith(departureCity: 'Saint-Denis', weightKg: 3).countries,
      state.countries,
    );
  });

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'step 1 → step 2 transitions update currentStep',
    build: () => makeBloc(repo),
    act: (bloc) => bloc
      ..add(
        FormStep1Submitted(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          desiredDate: DateTime(2026, 6, 15),
          dateToleranceDays: 2,
          transportMode: TransportMode.plane,
        ),
      )
      ..add(
        const FormStep2Submitted(
          weightKg: 5,
          parcelSize: ParcelSize.small,
          categories: ['Vêtements'],
          parcelValue: 120,
          parcelValueCurrency: SupportedCurrency.eur,
          customsRiskAcknowledged: false,
        ),
      ),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.currentStep,
        'currentStep',
        1,
      ),
      isA<PackageRequestFormState>().having(
        (s) => s.currentStep,
        'currentStep',
        2,
      ),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'submit complete → calls repo.create + Success state',
    build: () {
      when(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          countries: any(named: 'countries'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenAnswer((_) async => fakeRequest);
      return makeBloc(repo);
    },
    act: (bloc) => bloc
      ..add(
        FormStep1Submitted(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          countries: (departure: 'FR', arrival: 'SN'),
          desiredDate: DateTime(2026, 6, 15),
          dateToleranceDays: 2,
          transportMode: TransportMode.plane,
        ),
      )
      ..add(
        const FormStep2Submitted(
          weightKg: 5,
          parcelSize: ParcelSize.small,
          categories: ['Vêtements'],
          parcelValue: 120,
          parcelValueCurrency: SupportedCurrency.eur,
          customsRiskAcknowledged: false,
        ),
      )
      ..add(const FormStep3Submitted(targetPriceEur: 25)),
    skip: 2,
    expect: () => [
      // submitting + targetPriceEur posés dans le même emit
      isA<PackageRequestFormState>()
          .having(
            (s) => s.submissionStatus,
            'submissionStatus',
            FormSubmissionStatus.submitting,
          )
          .having((s) => s.targetPriceEur, 'targetPriceEur', 25.0),
      isA<PackageRequestFormState>()
          .having(
            (s) => s.submissionStatus,
            'submissionStatus',
            FormSubmissionStatus.success,
          )
          .having((s) => s.createdRequest, 'createdRequest', fakeRequest),
    ],
    verify: (_) {
      verify(
        () => repo.create(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          countries: (departure: 'FR', arrival: 'SN'),
          desiredDate: DateTime(2026, 6, 15),
          dateToleranceDays: 2,
          weightKg: 5,
          parcelSize: ParcelSize.small,
          transportMode: TransportMode.plane,
          categories: const ['Vêtements'],
          negotiable: true,
          acceptedPaymentMethods: kDefaultPackageRequestPaymentMethods,
          totalBudgetEur: 25,
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).called(1);
    },
  );

  // ── Devise (Tâche 13) ────────────────────────────────────────────────────────

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'PackageRequestCurrencyChanged puis submit → repo.create reçoit le code '
    'de la devise choisie',
    build: () {
      when(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          currency: any(named: 'currency'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenAnswer((_) async => fakeRequest);
      return makeBloc(repo);
    },
    act: (bloc) => bloc
      ..add(
        FormStep1Submitted(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          desiredDate: DateTime(2026, 6, 15),
          dateToleranceDays: 2,
          transportMode: TransportMode.plane,
        ),
      )
      ..add(
        const FormStep2Submitted(
          weightKg: 5,
          parcelSize: ParcelSize.small,
          categories: ['Vêtements'],
          parcelValue: 120,
          parcelValueCurrency: SupportedCurrency.eur,
          customsRiskAcknowledged: false,
        ),
      )
      ..add(const PackageRequestCurrencyChanged(SupportedCurrency.usd))
      ..add(const FormStep3Submitted(targetPriceEur: 25)),
    verify: (_) {
      final captured = verify(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          currency: captureAny(named: 'currency'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).captured;
      expect(captured.single, 'USD');
    },
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'sans PackageRequestCurrencyChanged, repo.create reçoit currency: null '
    '(le serveur retombe sur la devise du portefeuille)',
    build: () {
      when(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          currency: any(named: 'currency'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenAnswer((_) async => fakeRequest);
      return makeBloc(repo);
    },
    act: (bloc) => bloc
      ..add(
        FormStep1Submitted(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          desiredDate: DateTime(2026, 6, 15),
          dateToleranceDays: 2,
          transportMode: TransportMode.plane,
        ),
      )
      ..add(
        const FormStep2Submitted(
          weightKg: 5,
          parcelSize: ParcelSize.small,
          categories: ['Vêtements'],
          parcelValue: 120,
          parcelValueCurrency: SupportedCurrency.eur,
          customsRiskAcknowledged: false,
        ),
      )
      ..add(const FormStep3Submitted(targetPriceEur: 25)),
    verify: (_) {
      final captured = verify(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          currency: captureAny(named: 'currency'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).captured;
      expect(captured.single, isNull);
    },
  );

  // ── Brouillons (saveAsDraft) ────────────────────────────────────────────────
  final draftValidSeed = PackageRequestFormState(
    currentStep: 2,
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    desiredDate: DateTime(2026, 6, 15),
    dateToleranceDays: 2,
    transportMode: TransportMode.plane,
    weightKg: 5,
    parcelSize: ParcelSize.small,
    categories: const ['Vêtements'],
    totalBudgetEur: 25,
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'FormStep3Submitted(saveAsDraft: true) creates with saveAsDraft:true',
    build: () {
      when(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          saveAsDraft: any(named: 'saveAsDraft'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenAnswer((_) async => fakeRequest);
      return makeBloc(repo);
    },
    seed: () => draftValidSeed,
    act: (b) => b.add(const FormStep3Submitted(saveAsDraft: true)),
    verify: (b) {
      final captured = verify(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          saveAsDraft: captureAny(named: 'saveAsDraft'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).captured;
      expect(captured.single, isTrue);
    },
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'FormStep3Submitted() without saveAsDraft creates with saveAsDraft:false',
    build: () {
      when(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          saveAsDraft: any(named: 'saveAsDraft'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenAnswer((_) async => fakeRequest);
      return makeBloc(repo);
    },
    seed: () => draftValidSeed,
    act: (b) => b.add(const FormStep3Submitted()),
    verify: (b) {
      final captured = verify(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          saveAsDraft: captureAny(named: 'saveAsDraft'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).captured;
      expect(captured.single, isFalse);
    },
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'publier publie automatiquement si la creation revient en DRAFT',
    build: () {
      when(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          saveAsDraft: any(named: 'saveAsDraft'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenAnswer((_) async => fakeDraftRequest);
      when(() => repo.publish('r-1')).thenAnswer((_) async => fakeRequest);
      return makeBloc(repo);
    },
    seed: () => draftValidSeed,
    act: (b) => b.add(const FormStep3Submitted()),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.submissionStatus,
        'submissionStatus',
        FormSubmissionStatus.submitting,
      ),
      isA<PackageRequestFormState>()
          .having(
            (s) => s.submissionStatus,
            'submissionStatus',
            FormSubmissionStatus.success,
          )
          .having(
            (s) => s.createdRequest?.status,
            'createdRequest.status',
            PackageRequestStatus.open,
          ),
    ],
    verify: (_) {
      final captured = verify(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          saveAsDraft: captureAny(named: 'saveAsDraft'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).captured;
      expect(captured.single, isFalse);
      verify(() => repo.publish('r-1')).called(1);
    },
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'FormStep3Submitted sans budget ne crée pas la demande',
    build: () => makeBloc(repo),
    seed: () => draftValidSeed.copyWith(clearTotalBudgetEur: true),
    act: (b) => b.add(const FormStep3Submitted(saveAsDraft: true)),
    expect: () => [
      isA<PackageRequestFormState>()
          .having(
            (s) => s.submissionStatus,
            'submissionStatus',
            FormSubmissionStatus.error,
          )
          .having(
            (s) => s.formError,
            'formError',
            PackageRequestFormError.budgetRequired,
          )
          .having((s) => s.error, 'error', isNull)
          .having((s) => s.errorMessage, 'errorMessage', isNull)
          .having((s) => s.draftLimitMessage, 'draftLimitMessage', isNull),
    ],
    verify: (_) {
      verifyNever(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          saveAsDraft: any(named: 'saveAsDraft'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      );
    },
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    "échec typé (422) : l'état porte l'exception elle-même, pas seulement son "
    'texte, pour que le présenteur affiche la vraie cause et non « Erreur réseau »',
    build: () {
      when(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          saveAsDraft: any(named: 'saveAsDraft'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenThrow(
        const ValidationException(
          'Validation failed',
          code: 'request/budget-out-of-bounds',
        ),
      );
      return makeBloc(repo);
    },
    seed: () => draftValidSeed,
    act: (b) => b.add(const FormStep3Submitted()),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.submissionStatus,
        'submissionStatus',
        FormSubmissionStatus.submitting,
      ),
      isA<PackageRequestFormState>()
          .having(
            (s) => s.submissionStatus,
            'submissionStatus',
            FormSubmissionStatus.error,
          )
          .having((s) => s.errorMessage, 'errorMessage', 'Validation failed')
          .having(
            (s) => s.error,
            'error',
            isA<ValidationException>().having(
              (e) => e.code,
              'code',
              'request/budget-out-of-bounds',
            ),
          ),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'draft-limit-reached (403) sets draftLimitMessage, not the generic errorMessage',
    build: () {
      when(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          saveAsDraft: any(named: 'saveAsDraft'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/package-requests'),
          error: const ForbiddenException(
            'Limite de 1 brouillon(s) atteinte.',
            'draft-limit-reached',
          ),
        ),
      );
      return makeBloc(repo);
    },
    seed: () => draftValidSeed,
    act: (b) => b.add(const FormStep3Submitted(saveAsDraft: true)),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.submissionStatus,
        'submissionStatus',
        FormSubmissionStatus.submitting,
      ),
      isA<PackageRequestFormState>()
          .having(
            (s) => s.submissionStatus,
            'submissionStatus',
            FormSubmissionStatus.error,
          )
          .having(
            (s) => s.draftLimitMessage,
            'draftLimitMessage',
            'Limite de 1 brouillon(s) atteinte.',
          )
          .having((s) => s.errorMessage, 'errorMessage', isNull)
          // Relecture finale du lot K : l'exception typée doit être posée,
          // pour que l'écran puisse la résoudre via ErrorPresenter/le
          // catalogue au lieu d'afficher le detail brut du serveur.
          .having(
            (s) => s.error,
            'error',
            isA<ForbiddenException>().having(
              (e) => e.code,
              'code',
              'draft-limit-reached',
            ),
          ),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    // Régression : une tentative précédente ayant buté sur draft-limit-reached
    // laissait draftLimitMessage figé sur son ancien message ; une nouvelle
    // tentative échouant pour une raison différente (générique) devait quand
    // même en repartir propre, sans quoi les deux messages coexistent avec
    // des valeurs contradictoires dans le même state.
    'new submission after a previous draft-limit error clears the stale draftLimitMessage',
    build: () {
      when(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          saveAsDraft: any(named: 'saveAsDraft'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenThrow(Exception('boom'));
      return makeBloc(repo);
    },
    // État déjà porteur d'un draftLimitMessage périmé, comme après un 1er
    // échec draft-limit-reached lors d'une tentative précédente.
    seed: () => draftValidSeed.copyWith(
      submissionStatus: FormSubmissionStatus.error,
      draftLimitMessage: 'Limite de 1 brouillon(s) atteinte.',
    ),
    act: (b) => b.add(const FormStep3Submitted()),
    expect: () => [
      isA<PackageRequestFormState>()
          .having(
            (s) => s.submissionStatus,
            'submissionStatus',
            FormSubmissionStatus.submitting,
          )
          .having((s) => s.draftLimitMessage, 'draftLimitMessage', isNull),
      isA<PackageRequestFormState>()
          .having(
            (s) => s.submissionStatus,
            'submissionStatus',
            FormSubmissionStatus.error,
          )
          .having((s) => s.draftLimitMessage, 'draftLimitMessage', isNull)
          .having((s) => s.errorMessage, 'errorMessage', isNotNull),
    ],
  );

  // ── Mode édition ────────────────────────────────────────────────────────────
  final editRequest = PackageRequest(
    id: 'r-edit',
    senderId: 's-1',
    departureCity: 'Lyon',
    arrivalCity: 'Bamako',
    desiredDate: DateTime(2026, 7, 20),
    dateToleranceDays: 3,
    weightKg: 8,
    parcelSize: ParcelSize.medium,
    transportMode: TransportMode.plane,
    categories: const ['Vêtements'],
    status: PackageRequestStatus.open,
    createdAt: DateTime(2026, 5, 10),
    negotiable: false,
    targetPriceEur: 50.0, // net → brut attendu : 50 * 1.12 = 56
    acceptedPaymentMethods: const {PaymentMethod.stripe, PaymentMethod.cash},
  );

  test('mode édition : état initial pré-rempli (id, champs, budget brut)', () {
    final bloc = PackageRequestFormBloc(
      repo,
      analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
      editing: editRequest,
    );
    final s = bloc.state;
    expect(s.isEditing, true);
    expect(s.editingRequestId, 'r-edit');
    expect(s.departureCity, 'Lyon');
    expect(s.arrivalCity, 'Bamako');
    expect(s.weightKg, 8);
    expect(s.parcelSize, ParcelSize.medium);
    expect(s.negotiable, false);
    expect(s.acceptedPaymentMethods, {
      PaymentMethod.stripe,
      PaymentMethod.cash,
    });
    expect(s.totalBudgetEur, closeTo(56.0, 0.001));
    // I1 : la devise de la demande éditée (ici EUR, valeur par défaut de
    // editRequest), pas celle du portefeuille actif.
    expect(s.currency, SupportedCurrency.eur);
    bloc.close();
  });

  group('mode édition : budget brut sous grille de commission', () {
    PackageRequest request({double? gross, String? gridId}) => PackageRequest(
      id: 'r-grid',
      senderId: 's-1',
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      dateToleranceDays: 0,
      weightKg: 5,
      parcelSize: ParcelSize.small,
      transportMode: TransportMode.plane,
      status: PackageRequestStatus.open,
      createdAt: DateTime(2026, 10, 19),
      targetPriceEur: 20,
      grossPriceEur: gross,
      commissionGridId: gridId,
    );

    PackageRequestFormState prefilled(PackageRequest r) {
      final bloc = PackageRequestFormBloc(
        repo,
        analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
        editing: r,
      );
      addTearDown(bloc.close);
      return bloc.state;
    }

    test("l'édition préremplit grossPriceEur du serveur", () {
      useTestCommissionGrid();
      final s = prefilled(request(gross: 21.37, gridId: kTestGridId));
      expect(s.totalBudgetEur, 21.37);
      expect(s.commissionGridId, kTestGridId);
    });

    test('sans grille, grossPriceEur du serveur prime aussi sur le taux', () {
      // 20 × 1,12 = 22,40 en local : le brut du serveur l'emporte.
      expect(prefilled(request(gross: 22.5)).totalBudgetEur, 22.5);
    });

    test('sans grossPriceEur, sous grille, net 20 → 21,40', () {
      useTestCommissionGrid();
      expect(
        prefilled(request(gridId: kTestGridId)).totalBudgetEur,
        closeTo(21.40, 1e-9),
      );
    });

    test('demande sans grille figée, grille active : taux unique (créée '
        'avant les paliers, le back la recalcule ainsi)', () {
      useTestCommissionGrid();
      expect(prefilled(request()).totalBudgetEur, closeTo(22.40, 1e-9));
    });

    test('sans grossPriceEur, grille figée connue : calcul sur elle', () {
      // Aucune grille en vigueur, la grille figée de la demande est en cache.
      CommissionGridStore.put(testGrid757());
      addTearDown(CommissionGridStore.reset);
      final s = prefilled(request(gridId: kTestGridId));
      expect(s.totalBudgetEur, closeTo(21.40, 1e-9));
    });

    test('sans grossPriceEur, sans grille : taux unique (20 × 1,12)', () {
      expect(prefilled(request()).totalBudgetEur, closeTo(22.40, 1e-9));
    });
  });

  test('I1 : mode édition d\'une demande XOF : state.currency == xof, pas la '
      'devise du portefeuille', () {
    final xofEditRequest = PackageRequest(
      id: 'r-edit-xof',
      senderId: 's-1',
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      desiredDate: DateTime(2026, 7, 20),
      dateToleranceDays: 3,
      weightKg: 5,
      parcelSize: ParcelSize.small,
      transportMode: TransportMode.plane,
      status: PackageRequestStatus.open,
      createdAt: DateTime(2026, 5, 10),
      currency: 'XOF',
      acceptedPaymentMethods: const {PaymentMethod.cash},
    );
    final bloc = PackageRequestFormBloc(
      repo,
      analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
      editing: xofEditRequest,
    );
    expect(bloc.state.currency, SupportedCurrency.xof);
    bloc.close();
  });

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'mode édition : step 3 submit appelle repo.update (pas create) + Success',
    build: () {
      when(
        () => repo.update(
          any(),
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoUrl: any(named: 'photoUrl'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenAnswer((_) async => editRequest);
      return PackageRequestFormBloc(
        repo,
        analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
        editing: editRequest,
      );
    },
    act: (bloc) => bloc.add(const FormStep3Submitted()),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.submissionStatus,
        'status',
        FormSubmissionStatus.submitting,
      ),
      isA<PackageRequestFormState>()
          .having(
            (s) => s.submissionStatus,
            'status',
            FormSubmissionStatus.success,
          )
          .having((s) => s.createdRequest, 'saved', editRequest),
    ],
    verify: (_) {
      verify(
        () => repo.update(
          'r-edit',
          departureCity: 'Lyon',
          arrivalCity: 'Bamako',
          desiredDate: DateTime(2026, 7, 20),
          dateToleranceDays: 3,
          weightKg: 8,
          parcelSize: ParcelSize.medium,
          transportMode: TransportMode.plane,
          categories: const ['Vêtements'],
          negotiable: false,
          acceptedPaymentMethods: {PaymentMethod.stripe, PaymentMethod.cash},
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoUrl: any(named: 'photoUrl'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).called(1);
      verifyNever(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoUrl: any(named: 'photoUrl'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      );
    },
  );

  final editDraftRequest = PackageRequest(
    id: 'r-draft-edit',
    senderId: 's-1',
    departureCity: 'Lyon',
    arrivalCity: 'Bamako',
    desiredDate: DateTime(2026, 7, 20),
    dateToleranceDays: 3,
    weightKg: 8,
    parcelSize: ParcelSize.medium,
    transportMode: TransportMode.plane,
    categories: const ['Vêtements'],
    status: PackageRequestStatus.draft,
    createdAt: DateTime(2026, 5, 10),
    negotiable: false,
    targetPriceEur: 50.0,
    acceptedPaymentMethods: const {PaymentMethod.stripe, PaymentMethod.cash},
  );

  final publishedEditRequest = PackageRequest(
    id: 'r-draft-edit',
    senderId: 's-1',
    departureCity: 'Lyon',
    arrivalCity: 'Bamako',
    desiredDate: DateTime(2026, 7, 20),
    dateToleranceDays: 3,
    weightKg: 8,
    parcelSize: ParcelSize.medium,
    transportMode: TransportMode.plane,
    categories: const ['Vêtements'],
    status: PackageRequestStatus.open,
    createdAt: DateTime(2026, 5, 10),
    negotiable: false,
    targetPriceEur: 50.0,
    acceptedPaymentMethods: const {PaymentMethod.stripe, PaymentMethod.cash},
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'publier un brouillon édité appelle update puis publish',
    build: () {
      when(
        () => repo.update(
          any(),
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoUrl: any(named: 'photoUrl'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenAnswer((_) async => editDraftRequest);
      when(
        () => repo.publish('r-draft-edit'),
      ).thenAnswer((_) async => publishedEditRequest);
      return PackageRequestFormBloc(
        repo,
        analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
        editing: editDraftRequest,
      );
    },
    act: (bloc) => bloc.add(const FormStep3Submitted()),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.submissionStatus,
        'status',
        FormSubmissionStatus.submitting,
      ),
      isA<PackageRequestFormState>()
          .having(
            (s) => s.submissionStatus,
            'status',
            FormSubmissionStatus.success,
          )
          .having(
            (s) => s.createdRequest?.status,
            'createdRequest.status',
            PackageRequestStatus.open,
          ),
    ],
    verify: (_) {
      verify(() => repo.publish('r-draft-edit')).called(1);
    },
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'repo throws → Error state',
    build: () {
      when(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoUrl: any(named: 'photoUrl'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenThrow(Exception('boom'));
      return makeBloc(repo);
    },
    act: (bloc) => bloc
      ..add(
        FormStep1Submitted(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          desiredDate: DateTime(2026, 6, 15),
          dateToleranceDays: 2,
          transportMode: TransportMode.plane,
        ),
      )
      ..add(
        const FormStep2Submitted(
          weightKg: 5,
          parcelSize: ParcelSize.small,
          categories: ['Vêtements'],
          parcelValue: 120,
          parcelValueCurrency: SupportedCurrency.eur,
          customsRiskAcknowledged: false,
        ),
      )
      ..add(const PackageRequestTotalBudgetChanged(25))
      ..add(const FormStep3Submitted()),
    skip: 4,
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.submissionStatus,
        'submissionStatus',
        FormSubmissionStatus.error,
      ),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'FormReset → empty state',
    build: () => makeBloc(repo),
    seed: () =>
        const PackageRequestFormState(currentStep: 2, departureCity: 'X'),
    act: (bloc) => bloc.add(const FormReset()),
    expect: () => [const PackageRequestFormState()],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'FormStepBack on step 1 → step 0',
    build: () => makeBloc(repo),
    seed: () => const PackageRequestFormState(currentStep: 1),
    act: (bloc) => bloc.add(const FormStepBack()),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.currentStep,
        'currentStep',
        0,
      ),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'FormStepBack on step 0 → no state change',
    build: () => makeBloc(repo),
    act: (bloc) => bloc.add(const FormStepBack()),
    expect: () => [],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'toggle negotiable off updates state',
    build: () => makeBloc(repo),
    act: (b) => b.add(const PackageRequestNegotiableToggled(false)),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.negotiable,
        'negotiable',
        false,
      ),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'toggle CASH adds it to acceptedPaymentMethods',
    build: () => makeBloc(repo),
    seed: () => const PackageRequestFormState(
      acceptedPaymentMethods: {PaymentMethod.stripe},
    ),
    act: (b) =>
        b.add(const PackageRequestPaymentMethodToggled(PaymentMethod.cash)),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.acceptedPaymentMethods.contains(PaymentMethod.cash),
        'has CASH',
        true,
      ),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'toggle STRIPE when it is the only method keeps STRIPE (cannot empty) — no emission',
    build: () => makeBloc(repo),
    seed: () => const PackageRequestFormState(
      acceptedPaymentMethods: {PaymentMethod.stripe},
    ),
    act: (b) =>
        b.add(const PackageRequestPaymentMethodToggled(PaymentMethod.stripe)),
    // BLoC does not emit when the resulting set equals the current state.
    expect: () => [],
    verify: (b) =>
        expect(b.state.acceptedPaymentMethods, {PaymentMethod.stripe}),
  );

  // La devise borne les moyens : une demande en franc CFA ne peut pas cocher
  // la carte, que le serveur retirerait et que le fil proposerait pour rien.
  // Entrer en zone CFA coche le mobile money avec les espèces : l'expéditeur
  // n'a pas encore eu l'occasion de le refuser dans cette devise.
  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'passage en XOF retire la carte et coche mobile money et espèces',
    build: () => makeBloc(repo),
    seed: () => const PackageRequestFormState(currency: SupportedCurrency.eur),
    act: (b) =>
        b.add(const PackageRequestCurrencyChanged(SupportedCurrency.xof)),
    expect: () => [
      isA<PackageRequestFormState>()
          .having((s) => s.currency, 'currency', SupportedCurrency.xof)
          .having((s) => s.acceptedPaymentMethods, 'acceptedPaymentMethods', {
            PaymentMethod.mobileMoney,
            PaymentMethod.cash,
          }),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'premier seed en XAF (carte seule par défaut) coche mobile money et espèces',
    build: () => makeBloc(repo),
    seed: () => const PackageRequestFormState(),
    act: (b) =>
        b.add(const PackageRequestCurrencyChanged(SupportedCurrency.xaf)),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.acceptedPaymentMethods,
        'acceptedPaymentMethods',
        {PaymentMethod.mobileMoney, PaymentMethod.cash},
      ),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'passage de XOF à XAF garde le choix courant (mobile money décoché reste '
    'décoché)',
    build: () => makeBloc(repo),
    seed: () => const PackageRequestFormState(
      currency: SupportedCurrency.xof,
      acceptedPaymentMethods: {PaymentMethod.cash},
    ),
    act: (b) =>
        b.add(const PackageRequestCurrencyChanged(SupportedCurrency.xaf)),
    expect: () => [
      isA<PackageRequestFormState>()
          .having((s) => s.currency, 'currency', SupportedCurrency.xaf)
          .having((s) => s.acceptedPaymentMethods, 'acceptedPaymentMethods', {
            PaymentMethod.cash,
          }),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'passage de XOF (mobile money seul) à EUR retombe sur les espèces, jamais '
    'de mobile money hors zone CFA',
    build: () => makeBloc(repo),
    seed: () => const PackageRequestFormState(
      currency: SupportedCurrency.xof,
      acceptedPaymentMethods: {PaymentMethod.mobileMoney},
    ),
    act: (b) =>
        b.add(const PackageRequestCurrencyChanged(SupportedCurrency.eur)),
    expect: () => [
      isA<PackageRequestFormState>()
          .having((s) => s.currency, 'currency', SupportedCurrency.eur)
          .having((s) => s.acceptedPaymentMethods, 'acceptedPaymentMethods', {
            PaymentMethod.cash,
          }),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'passage en EUR garde le choix courant (carte et espèces restent possibles)',
    build: () => makeBloc(repo),
    seed: () => const PackageRequestFormState(
      currency: SupportedCurrency.xof,
      acceptedPaymentMethods: {PaymentMethod.cash},
    ),
    act: (b) =>
        b.add(const PackageRequestCurrencyChanged(SupportedCurrency.eur)),
    expect: () => [
      isA<PackageRequestFormState>()
          .having((s) => s.currency, 'currency', SupportedCurrency.eur)
          .having((s) => s.acceptedPaymentMethods, 'acceptedPaymentMethods', {
            PaymentMethod.cash,
          }),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'total budget changed updates state',
    build: () => makeBloc(repo),
    act: (b) => b.add(const PackageRequestTotalBudgetChanged(39.20)),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.totalBudgetEur,
        'totalBudgetEur',
        closeTo(39.20, 0.001),
      ),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    // Régression : le champ prix effacé (retour à null) restait bloqué sur
    // l'ancienne valeur — copyWith(totalBudgetEur: null) retombait sur
    // this.totalBudgetEur via `??`, laissant le bouton "Publier" actif alors
    // que le champ était vide à l'écran.
    'total budget cleared (null) after being set actually clears it',
    build: () => makeBloc(repo),
    seed: () => const PackageRequestFormState(totalBudgetEur: 39.20),
    act: (b) => b.add(const PackageRequestTotalBudgetChanged(null)),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.totalBudgetEur,
        'totalBudgetEur',
        isNull,
      ),
    ],
  );

  // ── Code promo (étape 3) ────────────────────────────────────────────────────

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'PackageRequestPromoCodeChanged met à jour promoCode',
    build: () => makeBloc(repo),
    act: (b) => b.add(const PackageRequestPromoCodeChanged('WELCOME6')),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.promoCode,
        'promoCode',
        'WELCOME6',
      ),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'PackageRequestPromoCodeChanged(null) efface promoCode',
    build: () => makeBloc(repo),
    seed: () => const PackageRequestFormState(promoCode: 'WELCOME6'),
    act: (b) => b.add(const PackageRequestPromoCodeChanged(null)),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.promoCode,
        'promoCode',
        isNull,
      ),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'PackageRequestPromoCodeChanged(\'\') efface promoCode',
    build: () => makeBloc(repo),
    seed: () => const PackageRequestFormState(promoCode: 'WELCOME6'),
    act: (b) => b.add(const PackageRequestPromoCodeChanged('')),
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.promoCode,
        'promoCode',
        isNull,
      ),
    ],
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'submit avec promoCode renseigné → transmis à repo.create',
    build: () {
      when(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          promoCode: any(named: 'promoCode'),
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).thenAnswer((_) async => fakeRequest);
      return makeBloc(repo);
    },
    seed: () => draftValidSeed.copyWith(promoCode: 'WELCOME6'),
    act: (bloc) => bloc.add(const FormStep3Submitted()),
    skip: 1,
    expect: () => [
      isA<PackageRequestFormState>().having(
        (s) => s.submissionStatus,
        'submissionStatus',
        FormSubmissionStatus.success,
      ),
    ],
    verify: (_) {
      verify(
        () => repo.create(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          desiredDate: any(named: 'desiredDate'),
          dateToleranceDays: any(named: 'dateToleranceDays'),
          weightKg: any(named: 'weightKg'),
          parcelSize: any(named: 'parcelSize'),
          transportMode: any(named: 'transportMode'),
          categories: any(named: 'categories'),
          negotiable: any(named: 'negotiable'),
          acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
          totalBudgetEur: any(named: 'totalBudgetEur'),
          description: any(named: 'description'),
          photoKeys: any(named: 'photoKeys'),
          pickupNeighborhood: any(named: 'pickupNeighborhood'),
          deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
          promoCode: 'WELCOME6',
          parcelValue: any(named: 'parcelValue'),
          parcelValueCurrency: any(named: 'parcelValueCurrency'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        ),
      ).called(1);
    },
  );

  blocTest<PackageRequestFormBloc, PackageRequestFormState>(
    'mode édition : état initial pré-rempli avec le promoCode existant',
    build: () => PackageRequestFormBloc(
      repo,
      analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
      editing: PackageRequest(
        id: 'r-edit',
        senderId: 's-1',
        departureCity: 'Lyon',
        arrivalCity: 'Bamako',
        desiredDate: DateTime(2026, 7, 20),
        dateToleranceDays: 3,
        weightKg: 8,
        parcelSize: ParcelSize.medium,
        transportMode: TransportMode.plane,
        categories: const ['Vêtements'],
        status: PackageRequestStatus.open,
        createdAt: DateTime(2026, 5, 10),
        promoCode: 'WELCOME6',
      ),
    ),
    act: (_) {},
    verify: (bloc) {
      expect(bloc.state.promoCode, 'WELCOME6');
    },
  );

  // ── Duplication (dupliquer / republier) ─────────────────────────────────
  group('duplicating', () {
    final source = PackageRequest(
      id: 'pr-old',
      senderId: 's',
      departureCity: 'Divo',
      arrivalCity: 'Annemasse',
      desiredDate: DateTime(2026, 9, 27),
      dateToleranceDays: 2,
      weightKg: 2,
      parcelSize: ParcelSize.small,
      transportMode: TransportMode.plane,
      status: PackageRequestStatus.expired,
      createdAt: DateTime.utc(2026, 9, 17),
      photoUrls: const ['https://x/1.jpg'],
      photoKeys: const ['k1'],
      // Un code promo ne se réutilise pas d'office (cf. _duplicatedFrom).
      promoCode: 'WELCOME6',
    );

    test('pré-remplit sans id d\'édition, ni photos, ni code promo', () {
      final bloc = PackageRequestFormBloc(
        repo,
        analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
        duplicating: PackageRequestDuplicate(source),
      );
      expect(bloc.state.editingRequestId, isNull);
      expect(bloc.state.departureCity, 'Divo');
      expect(bloc.state.desiredDate, DateTime(2026, 9, 27));
      expect(bloc.state.photoUrl, isNull);
      expect(bloc.state.promoCode, isNull);
      bloc.close();
    });

    test('republier : date vidée', () {
      final bloc = PackageRequestFormBloc(
        repo,
        analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
        duplicating: PackageRequestDuplicate(source, clearDate: true),
      );
      expect(bloc.state.desiredDate, isNull);
      expect(bloc.state.arrivalCity, 'Annemasse');
      bloc.close();
    });
  });

  // ── Date facultative (« Date flexible ») ─────────────────────────────────
  group('date facultative', () {
    void stubCreate(PackageRequest answer) => when(
      () => repo.create(
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        desiredDate: any(named: 'desiredDate'),
        dateToleranceDays: any(named: 'dateToleranceDays'),
        weightKg: any(named: 'weightKg'),
        parcelSize: any(named: 'parcelSize'),
        transportMode: any(named: 'transportMode'),
        categories: any(named: 'categories'),
        negotiable: any(named: 'negotiable'),
        acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
        totalBudgetEur: any(named: 'totalBudgetEur'),
        description: any(named: 'description'),
        photoKeys: any(named: 'photoKeys'),
        pickupNeighborhood: any(named: 'pickupNeighborhood'),
        deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
        parcelValue: any(named: 'parcelValue'),
        parcelValueCurrency: any(named: 'parcelValueCurrency'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
      ),
    ).thenAnswer((_) async => answer);

    blocTest<PackageRequestFormBloc, PackageRequestFormState>(
      'sans date : repo.create reçoit desiredDate et dateToleranceDays null',
      build: () {
        stubCreate(fakeRequest);
        return makeBloc(repo);
      },
      act: (bloc) => bloc
        ..add(
          const FormStep1Submitted(
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            desiredDate: null,
            dateToleranceDays: null,
            transportMode: TransportMode.plane,
          ),
        )
        ..add(
          const FormStep2Submitted(
            weightKg: 5,
            parcelSize: ParcelSize.small,
            categories: ['Vêtements'],
            parcelValue: 120,
            parcelValueCurrency: SupportedCurrency.eur,
            customsRiskAcknowledged: false,
          ),
        )
        ..add(const FormStep3Submitted(targetPriceEur: 25)),
      verify: (_) {
        verify(
          () => repo.create(
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            desiredDate: null,
            dateToleranceDays: null,
            weightKg: 5,
            parcelSize: ParcelSize.small,
            transportMode: TransportMode.plane,
            categories: const ['Vêtements'],
            negotiable: true,
            acceptedPaymentMethods: kDefaultPackageRequestPaymentMethods,
            totalBudgetEur: 25,
            parcelValue: any(named: 'parcelValue'),
            parcelValueCurrency: any(named: 'parcelValueCurrency'),
            customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
          ),
        ).called(1);
      },
    );

    blocTest<PackageRequestFormBloc, PackageRequestFormState>(
      'étape 1 sans date après une date : date et souplesse effacées',
      build: () => makeBloc(repo),
      act: (bloc) => bloc
        ..add(
          FormStep1Submitted(
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            desiredDate: DateTime(2026, 6, 15),
            dateToleranceDays: 3,
            transportMode: TransportMode.plane,
          ),
        )
        ..add(
          const FormStep1Submitted(
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            desiredDate: null,
            dateToleranceDays: 3,
            transportMode: TransportMode.plane,
          ),
        ),
      skip: 1,
      expect: () => [
        isA<PackageRequestFormState>()
            .having((s) => s.desiredDate, 'desiredDate', isNull)
            .having((s) => s.dateToleranceDays, 'dateToleranceDays', isNull)
            .having((s) => s.currentStep, 'currentStep', 1),
      ],
    );

    blocTest<PackageRequestFormBloc, PackageRequestFormState>(
      'FormDesiredDateCleared retire la date et la souplesse',
      build: () => PackageRequestFormBloc(
        repo,
        analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
        editing: fakeRequest,
      ),
      act: (bloc) => bloc.add(const FormDesiredDateCleared()),
      expect: () => [
        isA<PackageRequestFormState>()
            .having((s) => s.desiredDate, 'desiredDate', isNull)
            .having((s) => s.dateToleranceDays, 'dateToleranceDays', isNull)
            .having((s) => s.departureCity, 'departureCity', 'Paris'),
      ],
    );

    test('copyWith(clearDesiredDate) prime sur une date passée', () {
      final s = PackageRequestFormState(
        desiredDate: DateTime(2026, 6, 15),
        dateToleranceDays: 2,
      ).copyWith(desiredDate: DateTime(2026, 7), clearDesiredDate: true);
      expect(s.desiredDate, isNull);
      expect(s.dateToleranceDays, isNull);
    });

    final flexibleRequest = PackageRequest(
      id: 'r-flex',
      senderId: 's-1',
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      dateToleranceDays: 0,
      weightKg: 5,
      parcelSize: ParcelSize.small,
      transportMode: TransportMode.plane,
      categories: const ['Vêtements'],
      status: PackageRequestStatus.open,
      createdAt: DateTime(2026, 5, 10),
    );

    blocTest<PackageRequestFormBloc, PackageRequestFormState>(
      'édition d\'une demande sans date : repo.update reçoit null',
      build: () {
        when(
          () => repo.update(
            any(),
            departureCity: any(named: 'departureCity'),
            arrivalCity: any(named: 'arrivalCity'),
            desiredDate: any(named: 'desiredDate'),
            dateToleranceDays: any(named: 'dateToleranceDays'),
            weightKg: any(named: 'weightKg'),
            parcelSize: any(named: 'parcelSize'),
            transportMode: any(named: 'transportMode'),
            categories: any(named: 'categories'),
            negotiable: any(named: 'negotiable'),
            acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
            totalBudgetEur: any(named: 'totalBudgetEur'),
            description: any(named: 'description'),
            photoUrl: any(named: 'photoUrl'),
            pickupNeighborhood: any(named: 'pickupNeighborhood'),
            deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
            parcelValue: any(named: 'parcelValue'),
            parcelValueCurrency: any(named: 'parcelValueCurrency'),
            customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
          ),
        ).thenAnswer((_) async => flexibleRequest);
        return PackageRequestFormBloc(
          repo,
          analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
          editing: flexibleRequest,
        );
      },
      act: (bloc) => bloc.add(const FormStep3Submitted(targetPriceEur: 25)),
      verify: (_) {
        verify(
          () => repo.update(
            'r-flex',
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            desiredDate: null,
            dateToleranceDays: null,
            weightKg: any(named: 'weightKg'),
            parcelSize: any(named: 'parcelSize'),
            transportMode: any(named: 'transportMode'),
            categories: any(named: 'categories'),
            negotiable: any(named: 'negotiable'),
            acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
            totalBudgetEur: any(named: 'totalBudgetEur'),
            description: any(named: 'description'),
            photoUrl: any(named: 'photoUrl'),
            pickupNeighborhood: any(named: 'pickupNeighborhood'),
            deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
            parcelValue: any(named: 'parcelValue'),
            parcelValueCurrency: any(named: 'parcelValueCurrency'),
            customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
          ),
        ).called(1);
      },
    );
  });

  // ── Valeur du colis et case douane (yadony-back #810) ──────────────────────
  group('valeur du colis', () {
    PackageRequest request({
      PackageRequestStatus status = PackageRequestStatus.open,
      String currency = 'EUR',
      double? parcelValue,
      String? parcelValueCurrency,
      bool highValueParcel = false,
    }) => PackageRequest(
      id: 'r-value',
      senderId: 's-1',
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      desiredDate: DateTime(2026, 7, 20),
      dateToleranceDays: 2,
      weightKg: 6,
      parcelSize: ParcelSize.medium,
      transportMode: TransportMode.plane,
      categories: const ['Vêtements'],
      status: status,
      createdAt: DateTime(2026, 5, 10),
      targetPriceEur: 50,
      currency: currency,
      parcelValue: parcelValue,
      parcelValueCurrency: parcelValueCurrency,
      highValueParcel: highValueParcel,
    );

    PackageRequestFormBloc editBloc(PackageRequest r) => PackageRequestFormBloc(
      repo,
      analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
      editing: r,
    );

    void stubCreate() => when(
      () => repo.create(
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        desiredDate: any(named: 'desiredDate'),
        dateToleranceDays: any(named: 'dateToleranceDays'),
        weightKg: any(named: 'weightKg'),
        parcelSize: any(named: 'parcelSize'),
        transportMode: any(named: 'transportMode'),
        categories: any(named: 'categories'),
        negotiable: any(named: 'negotiable'),
        acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
        totalBudgetEur: any(named: 'totalBudgetEur'),
        description: any(named: 'description'),
        photoUrl: any(named: 'photoUrl'),
        pickupNeighborhood: any(named: 'pickupNeighborhood'),
        deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
        photoKeys: any(named: 'photoKeys'),
        saveAsDraft: any(named: 'saveAsDraft'),
        promoCode: any(named: 'promoCode'),
        currency: any(named: 'currency'),
        parcelValue: any(named: 'parcelValue'),
        parcelValueCurrency: any(named: 'parcelValueCurrency'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
      ),
    ).thenAnswer((_) async => fakeRequest);

    void stubUpdate(PackageRequest answer) => when(
      () => repo.update(
        any(),
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        desiredDate: any(named: 'desiredDate'),
        dateToleranceDays: any(named: 'dateToleranceDays'),
        weightKg: any(named: 'weightKg'),
        parcelSize: any(named: 'parcelSize'),
        transportMode: any(named: 'transportMode'),
        categories: any(named: 'categories'),
        negotiable: any(named: 'negotiable'),
        acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
        totalBudgetEur: any(named: 'totalBudgetEur'),
        description: any(named: 'description'),
        photoUrl: any(named: 'photoUrl'),
        pickupNeighborhood: any(named: 'pickupNeighborhood'),
        deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
        photoKeys: any(named: 'photoKeys'),
        promoCode: any(named: 'promoCode'),
        parcelValue: any(named: 'parcelValue'),
        parcelValueCurrency: any(named: 'parcelValueCurrency'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
      ),
    ).thenAnswer((_) async => answer);

    blocTest<PackageRequestFormBloc, PackageRequestFormState>(
      '_onStep2_stores_parcelValue_currency_and_ack',
      build: () => makeBloc(repo),
      seed: () => const PackageRequestFormState(currentStep: 1),
      act: (bloc) => bloc.add(
        const FormStep2Submitted(
          weightKg: 5,
          parcelSize: ParcelSize.medium,
          categories: ['Vêtements'],
          parcelValue: 450000,
          parcelValueCurrency: SupportedCurrency.xof,
          customsRiskAcknowledged: true,
        ),
      ),
      expect: () => [
        isA<PackageRequestFormState>()
            .having((s) => s.currentStep, 'currentStep', 2)
            .having((s) => s.weightKg, 'weightKg', 5)
            .having((s) => s.parcelValue, 'parcelValue', 450000)
            .having(
              (s) => s.parcelValueCurrency,
              'parcelValueCurrency',
              SupportedCurrency.xof,
            )
            .having(
              (s) => s.customsRiskAcknowledged,
              'customsRiskAcknowledged',
              isTrue,
            ),
      ],
    );

    blocTest<PackageRequestFormBloc, PackageRequestFormState>(
      'étape 2 revalidée sous le seuil : la case retombe à false',
      build: () => makeBloc(repo),
      seed: () => const PackageRequestFormState(
        currentStep: 1,
        parcelValue: 900,
        parcelValueCurrency: SupportedCurrency.eur,
        customsRiskAcknowledged: true,
      ),
      act: (bloc) => bloc.add(
        const FormStep2Submitted(
          weightKg: 5,
          parcelSize: ParcelSize.medium,
          parcelValue: 300,
          parcelValueCurrency: SupportedCurrency.eur,
          customsRiskAcknowledged: false,
        ),
      ),
      expect: () => [
        isA<PackageRequestFormState>()
            .having((s) => s.parcelValue, 'parcelValue', 300)
            .having(
              (s) => s.customsRiskAcknowledged,
              'customsRiskAcknowledged',
              isFalse,
            ),
      ],
    );

    blocTest<PackageRequestFormBloc, PackageRequestFormState>(
      'create_sends_parcelValue_fields (la valeur garde sa propre devise)',
      build: () {
        stubCreate();
        return makeBloc(repo);
      },
      act: (bloc) async {
        bloc
          ..add(
            FormStep1Submitted(
              departureCity: 'Paris',
              arrivalCity: 'Dakar',
              desiredDate: DateTime(2026, 6, 15),
              dateToleranceDays: 2,
              transportMode: TransportMode.plane,
            ),
          )
          ..add(
            const FormStep2Submitted(
              weightKg: 5,
              parcelSize: ParcelSize.small,
              categories: ['Vêtements'],
              parcelValue: 820,
              parcelValueCurrency: SupportedCurrency.eur,
              customsRiskAcknowledged: true,
            ),
          )
          // Budget passé en F CFA à l'étape 3 : la valeur reste en euros.
          ..add(const PackageRequestCurrencyChanged(SupportedCurrency.xof))
          ..add(const FormStep3Submitted(targetPriceEur: 20000));
      },
      verify: (_) {
        verify(
          () => repo.create(
            departureCity: any(named: 'departureCity'),
            arrivalCity: any(named: 'arrivalCity'),
            desiredDate: any(named: 'desiredDate'),
            dateToleranceDays: any(named: 'dateToleranceDays'),
            weightKg: any(named: 'weightKg'),
            parcelSize: any(named: 'parcelSize'),
            transportMode: any(named: 'transportMode'),
            categories: any(named: 'categories'),
            negotiable: any(named: 'negotiable'),
            acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
            totalBudgetEur: any(named: 'totalBudgetEur'),
            description: any(named: 'description'),
            photoUrl: any(named: 'photoUrl'),
            pickupNeighborhood: any(named: 'pickupNeighborhood'),
            deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
            photoKeys: any(named: 'photoKeys'),
            saveAsDraft: any(named: 'saveAsDraft'),
            promoCode: any(named: 'promoCode'),
            // Budget en F CFA, valeur dans sa propre devise (euros).
            currency: 'XOF',
            parcelValue: 820,
            parcelValueCurrency: 'EUR',
            customsRiskAcknowledged: true,
          ),
        ).called(1);
      },
    );

    blocTest<PackageRequestFormBloc, PackageRequestFormState>(
      'update_sends_parcelValue_fields',
      build: () {
        final r = request(
          parcelValue: 900,
          parcelValueCurrency: 'EUR',
          highValueParcel: true,
        );
        stubUpdate(r);
        return editBloc(r);
      },
      act: (bloc) => bloc
        ..add(
          const FormStep2Submitted(
            weightKg: 6,
            parcelSize: ParcelSize.medium,
            categories: ['Vêtements'],
            parcelValue: 1200,
            parcelValueCurrency: SupportedCurrency.eur,
            customsRiskAcknowledged: true,
          ),
        )
        ..add(const FormStep3Submitted()),
      verify: (_) {
        verify(
          () => repo.update(
            'r-value',
            departureCity: any(named: 'departureCity'),
            arrivalCity: any(named: 'arrivalCity'),
            desiredDate: any(named: 'desiredDate'),
            dateToleranceDays: any(named: 'dateToleranceDays'),
            weightKg: any(named: 'weightKg'),
            parcelSize: any(named: 'parcelSize'),
            transportMode: any(named: 'transportMode'),
            categories: any(named: 'categories'),
            negotiable: any(named: 'negotiable'),
            acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
            totalBudgetEur: any(named: 'totalBudgetEur'),
            description: any(named: 'description'),
            photoUrl: any(named: 'photoUrl'),
            pickupNeighborhood: any(named: 'pickupNeighborhood'),
            deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
            photoKeys: any(named: 'photoKeys'),
            promoCode: any(named: 'promoCode'),
            parcelValue: 1200,
            parcelValueCurrency: 'EUR',
            customsRiskAcknowledged: true,
          ),
        ).called(1);
      },
    );

    blocTest<PackageRequestFormBloc, PackageRequestFormState>(
      'édition sans repasser par l\'étape 2 : la valeur relue repart telle '
      'quelle, signature comprise',
      build: () {
        final r = request(
          currency: 'XOF',
          parcelValue: 450000,
          parcelValueCurrency: 'XOF',
          highValueParcel: true,
        );
        stubUpdate(r);
        return editBloc(r);
      },
      act: (bloc) => bloc.add(const FormStep3Submitted()),
      verify: (_) {
        verify(
          () => repo.update(
            'r-value',
            departureCity: any(named: 'departureCity'),
            arrivalCity: any(named: 'arrivalCity'),
            desiredDate: any(named: 'desiredDate'),
            dateToleranceDays: any(named: 'dateToleranceDays'),
            weightKg: any(named: 'weightKg'),
            parcelSize: any(named: 'parcelSize'),
            transportMode: any(named: 'transportMode'),
            categories: any(named: 'categories'),
            negotiable: any(named: 'negotiable'),
            acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
            totalBudgetEur: any(named: 'totalBudgetEur'),
            description: any(named: 'description'),
            photoUrl: any(named: 'photoUrl'),
            pickupNeighborhood: any(named: 'pickupNeighborhood'),
            deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
            photoKeys: any(named: 'photoKeys'),
            promoCode: any(named: 'promoCode'),
            parcelValue: 450000,
            parcelValueCurrency: 'XOF',
            customsRiskAcknowledged: true,
          ),
        ).called(1);
      },
    );

    group('edit_reloads_parcelValue_from_request', () {
      test('demande publiée de grande valeur : valeur, devise et case '
          'cochée (signée côté serveur)', () {
        final bloc = editBloc(
          request(
            parcelValue: 900,
            parcelValueCurrency: 'EUR',
            highValueParcel: true,
          ),
        );
        expect(bloc.state.parcelValue, 900);
        expect(bloc.state.parcelValueCurrency, SupportedCurrency.eur);
        expect(bloc.state.customsRiskAcknowledged, isTrue);
        bloc.close();
      });

      test('brouillon de grande valeur : case à recocher', () {
        final bloc = editBloc(
          request(
            status: PackageRequestStatus.draft,
            parcelValue: 900,
            parcelValueCurrency: 'EUR',
            highValueParcel: true,
          ),
        );
        expect(bloc.state.parcelValue, 900);
        expect(bloc.state.customsRiskAcknowledged, isFalse);
        bloc.close();
      });

      test('demande publiée sous le seuil : case décochée', () {
        final bloc = editBloc(
          request(parcelValue: 300, parcelValueCurrency: 'EUR'),
        );
        expect(bloc.state.parcelValue, 300);
        expect(bloc.state.customsRiskAcknowledged, isFalse);
        bloc.close();
      });

      test(
        'devise de la valeur absente : repli sur la devise de la demande',
        () {
          final bloc = editBloc(request(currency: 'XOF', parcelValue: 100000));
          expect(bloc.state.parcelValueCurrency, SupportedCurrency.xof);
          bloc.close();
        },
      );

      test('devise de la valeur distincte de celle du budget', () {
        final bloc = editBloc(
          request(
            currency: 'XOF',
            parcelValue: 800,
            parcelValueCurrency: 'EUR',
            highValueParcel: true,
          ),
        );
        expect(bloc.state.currency, SupportedCurrency.xof);
        expect(bloc.state.parcelValueCurrency, SupportedCurrency.eur);
        bloc.close();
      });

      test('demande d\'avant la fonction (back antérieur) : pas de valeur', () {
        final bloc = editBloc(request());
        expect(bloc.state.parcelValue, isNull);
        expect(bloc.state.parcelValueCurrency, SupportedCurrency.eur);
        expect(bloc.state.customsRiskAcknowledged, isFalse);
        bloc.close();
      });
    });

    test('dupliquer : valeur et devise reprises, case à recocher', () {
      final bloc = PackageRequestFormBloc(
        repo,
        analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
        duplicating: PackageRequestDuplicate(
          request(
            parcelValue: 900,
            parcelValueCurrency: 'EUR',
            highValueParcel: true,
          ),
        ),
      );
      expect(bloc.state.parcelValue, 900);
      expect(bloc.state.parcelValueCurrency, SupportedCurrency.eur);
      expect(bloc.state.customsRiskAcknowledged, isFalse);
      bloc.close();
    });

    test('copyWith : clearParcelValue efface la valeur, garde le reste', () {
      const s = PackageRequestFormState(
        parcelValue: 900,
        parcelValueCurrency: SupportedCurrency.eur,
        customsRiskAcknowledged: true,
      );
      expect(s.copyWith(weightKg: 3).parcelValue, 900);
      final cleared = s.copyWith(clearParcelValue: true);
      expect(cleared.parcelValue, isNull);
      expect(cleared.parcelValueCurrency, SupportedCurrency.eur);
      expect(s.copyWith(customsRiskAcknowledged: false), isNot(s));
      expect(s.copyWith(parcelValue: 901), isNot(s));
      expect(s.copyWith(parcelValueCurrency: SupportedCurrency.xof), isNot(s));
    });
  });
}
