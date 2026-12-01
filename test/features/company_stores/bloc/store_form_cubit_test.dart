import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/store_form_cubit.dart';
import 'package:dony/features/company_stores/bloc/store_hours_draft.dart';
import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/store_request.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _FakeStoreRequest extends Fake implements StoreRequest {}

const _cocody = AddressData(
  label: 'Rue des Jardins, Cocody, Abidjan',
  lat: 5.35,
  lng: -3.98,
  city: 'Abidjan',
  country: 'CI',
);

final _store = StoreModel(
  id: 's1',
  name: 'Abidjan, Cocody',
  addressLabel: 'Rue des Jardins, Cocody, Abidjan',
  city: 'Abidjan',
  country: 'CI',
  lat: 5.35,
  lng: -3.98,
  timezone: 'Africa/Abidjan',
  phoneE164: '+2250700000000',
  openingHours: StoreHoursModel.fromJson({
    'monday': [
      {'open': '08:00', 'close': '18:00'},
    ],
  }),
);

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;

  setUpAll(() => registerFallbackValue(_FakeStoreRequest()));

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(() => repo.createStore(any())).thenAnswer((_) async => _store);
    when(() => repo.updateStore(any(), any())).thenAnswer((_) async => _store);
  });

  StoreFormCubit create() => StoreFormCubit(repo, analytics);

  /// Formulaire de création rempli, valide.
  StoreFormCubit filled() => create()
    ..nameChanged('  Abidjan, Cocody ')
    ..addressTextChanged('Rue des Jardins')
    ..addressResolved(_cocody, displayedText: 'Rue des Jardins');

  group('création', () {
    test('état de départ : horaires par défaut, pays par défaut', () {
      final cubit = create();
      expect(cubit.state.status, StoreFormStatus.editing);
      expect(cubit.state.isEditing, isFalse);
      expect(cubit.state.country, 'FR');
      expect(cubit.state.hours, StoreHoursDraft.initial());
      expect(cubit.state.showErrors, isFalse);
    });

    blocTest<StoreFormCubit, StoreFormState>(
      'create_validates_hours_before_sending : ouverture après fermeture, '
      'rien n’est envoyé',
      build: filled,
      act: (c) => c
        ..rangeChanged(index: 0, open: 1080, close: 480)
        ..submit(),
      verify: (c) {
        verifyNever(() => repo.createStore(any()));
        expect(c.state.showErrors, isTrue);
        expect(c.state.hoursIssues, const [
          HoursIssue(HoursIssueKind.openNotBeforeClose),
        ]);
        expect(c.state.status, StoreFormStatus.editing);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.companyStoreFormInvalid,
            properties: {'fields': 'hours'},
          ),
        ).called(1);
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'create_validates_hours_before_sending : chevauchement, rien n’est envoyé',
      build: filled,
      act: (c) => c
        ..rangeChanged(index: 0, open: 480, close: 780)
        ..rangeAdded()
        ..rangeChanged(index: 1, open: 720, close: 1080)
        ..submit(),
      verify: (c) {
        verifyNever(() => repo.createStore(any()));
        expect(c.state.hoursIssues, const [HoursIssue(HoursIssueKind.overlap)]);
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'create_validates_hours_before_sending : jamais plus de 3 plages',
      build: filled,
      act: (c) => c
        ..rangeAdded()
        ..rangeAdded()
        ..rangeAdded()
        ..submit(),
      verify: (c) {
        expect(c.state.hours.rangesFor('monday'), hasLength(3));
        final sent =
            verify(() => repo.createStore(captureAny())).captured.single
                as StoreRequest;
        expect(sent.openingHours.rangesFor('monday'), hasLength(3));
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'nom et adresse manquants : erreurs visibles, rien n’est envoyé',
      build: create,
      act: (c) => c.submit(),
      verify: (c) {
        verifyNever(() => repo.createStore(any()));
        expect(c.state.nameMissing, isTrue);
        expect(c.state.addressMissing, isTrue);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.companyStoreFormInvalid,
            properties: {'fields': 'name,address'},
          ),
        ).called(1);
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'adresse tapée sans être choisie dans la liste : refusée',
      build: () => create()
        ..nameChanged('Paris 18e')
        ..addressTextChanged('12 rue Marcadet'),
      act: (c) => c.submit(),
      verify: (c) {
        verifyNever(() => repo.createStore(any()));
        expect(c.state.addressMissing, isFalse);
        expect(c.state.addressNotLocated, isTrue);
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'adresse retouchée après le choix : position perdue',
      build: filled,
      act: (c) => c.addressTextChanged('Rue des Jardins 2'),
      verify: (c) {
        expect(c.state.lat, isNull);
        expect(c.state.addressNotLocated, isTrue);
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'envoi : corps complet, nom nettoyé, ville et pays de l’adresse, fuseau '
      'du pays, téléphone mis à l’international',
      build: filled,
      act: (c) => c
        ..phoneChanged('07 00 00 00 00')
        ..submit(),
      expect: () => [
        isA<StoreFormState>().having(
          (s) => s.status,
          'status',
          StoreFormStatus.submitting,
        ),
        isA<StoreFormState>().having(
          (s) => s.status,
          'status',
          StoreFormStatus.saved,
        ),
      ],
      skip: 1,
      verify: (_) {
        final sent =
            verify(() => repo.createStore(captureAny())).captured.single
                as StoreRequest;
        expect(sent.toJson(), {
          'name': 'Abidjan, Cocody',
          'addressLabel': 'Rue des Jardins, Cocody, Abidjan',
          'city': 'Abidjan',
          'country': 'CI',
          'lat': 5.35,
          'lng': -3.98,
          'phoneE164': '+2250700000000',
          'timezone': 'Africa/Abidjan',
          'openingHours': StoreHoursDraft.initial().toModel().toJson(),
        });
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.companyStoreSaved,
            properties: {
              'mode': 'create',
              'has_phone': true,
              'open_days': 6,
              'max_ranges': 1,
            },
          ),
        ).called(1);
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'téléphone vide : absent du corps',
      build: filled,
      act: (c) => c.submit(),
      verify: (_) {
        final sent =
            verify(() => repo.createStore(captureAny())).captured.single
                as StoreRequest;
        expect(sent.toJson().containsKey('phoneE164'), isFalse);
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'téléphone impossible : refusé avant l’envoi',
      build: filled,
      act: (c) => c
        ..phoneChanged('12')
        ..submit(),
      verify: (c) {
        verifyNever(() => repo.createStore(any()));
        expect(c.state.phoneInvalid, isTrue);
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'refus du serveur : retour au formulaire avec l’erreur, échec tracé',
      setUp: () => when(() => repo.createStore(any())).thenThrow(
        const ConflictException('limit', code: 'store-limit-reached'),
      ),
      build: filled,
      act: (c) => c.submit(),
      verify: (c) {
        expect(c.state.status, StoreFormStatus.editing);
        expect(c.state.error?.code, 'store-limit-reached');
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.companyStoreSaveFailed,
            properties: {'mode': 'create', 'error_code': 'store-limit-reached'},
          ),
        ).called(1);
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'fonction absente : unavailable, aucune erreur à afficher',
      setUp: () => when(
        () => repo.createStore(any()),
      ).thenThrow(const StoresUnavailableException(status: 404)),
      build: filled,
      act: (c) => c.submit(),
      verify: (c) {
        expect(c.state.status, StoreFormStatus.unavailable);
        expect(c.state.error, isNull);
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'adresse sans pays connu : le pays choisi reste',
      build: () => create()
        ..countryChanged('SN')
        ..addressResolved(
          const AddressData(label: 'Plateau', lat: 14.7, lng: -17.4),
          displayedText: 'Plateau',
        ),
      verify: (c) {
        expect(c.state.country, 'SN');
        expect(c.state.city, '');
        expect(c.state.cityMissing, isTrue);
      },
    );
  });

  group('modification', () {
    StoreFormCubit edit() =>
        StoreFormCubit(repo, analytics, storeId: 's1', initial: _store);

    test('reprend le magasin tel quel', () {
      final s = edit().state;
      expect(s.isEditing, isTrue);
      expect(s.status, StoreFormStatus.editing);
      expect(s.name, 'Abidjan, Cocody');
      expect(s.addressText, 'Rue des Jardins, Cocody, Abidjan');
      expect(s.lat, 5.35);
      expect(s.city, 'Abidjan');
      expect(s.country, 'CI');
      expect(s.phone, '+2250700000000');
      expect(s.hours, StoreHoursDraft.fromModel(_store.openingHours));
    });

    blocTest<StoreFormCubit, StoreFormState>(
      'adresse inchangée : fuseau du magasin gardé, PUT',
      build: edit,
      act: (c) => c
        ..nameChanged('Cocody')
        ..submit(),
      verify: (_) {
        final captured = verify(
          () => repo.updateStore('s1', captureAny()),
        ).captured;
        final sent = captured.single as StoreRequest;
        expect(sent.name, 'Cocody');
        expect(sent.timezone, 'Africa/Abidjan');
        expect(sent.phoneE164, '+2250700000000');
        verifyNever(() => repo.createStore(any()));
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'même pays, adresse déplacée : fuseau recalculé',
      build: edit,
      act: (c) => c
        ..addressTextChanged('Plateau')
        ..addressResolved(
          const AddressData(
            label: 'Plateau, Abidjan',
            lat: 5.32,
            lng: -4.02,
            city: 'Abidjan',
            country: 'CI',
          ),
          displayedText: 'Plateau',
        )
        ..submit(),
      verify: (_) {
        final sent =
            verify(() => repo.updateStore('s1', captureAny())).captured.single
                as StoreRequest;
        expect(sent.lat, 5.32);
        expect(sent.timezone, 'Africa/Abidjan');
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'fuseau d’origine gardé seulement si la position ne bouge pas',
      build: () => StoreFormCubit(
        repo,
        analytics,
        storeId: 's1',
        initial: StoreModel(
          id: 's1',
          name: 'Cocody',
          addressLabel: 'Rue des Jardins',
          city: 'Abidjan',
          country: 'CI',
          lat: 5.35,
          lng: -3.98,
          timezone: 'Europe/Paris',
          openingHours: _store.openingHours,
        ),
      ),
      act: (c) => c
        ..addressTextChanged('Rue des Jardins 2')
        ..addressResolved(
          const AddressData(
            label: 'Rue des Jardins 2, Abidjan',
            lat: 5.36,
            lng: -3.97,
            city: 'Abidjan',
            country: 'CI',
          ),
          displayedText: 'Rue des Jardins 2',
        )
        ..submit(),
      verify: (_) {
        final sent =
            verify(() => repo.updateStore('s1', captureAny())).captured.single
                as StoreRequest;
        // Le fuseau faux d'origine est corrigé dès que la position change.
        expect(sent.timezone, 'Africa/Abidjan');
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'pays changé : fuseau recalculé',
      build: edit,
      act: (c) => c
        ..addressTextChanged('Plateau')
        ..addressResolved(
          const AddressData(
            label: 'Plateau, Dakar',
            lat: 14.67,
            lng: -17.43,
            city: 'Dakar',
            country: 'SN',
          ),
          displayedText: 'Plateau',
        )
        ..submit(),
      verify: (_) {
        final sent =
            verify(() => repo.updateStore('s1', captureAny())).captured.single
                as StoreRequest;
        expect(sent.country, 'SN');
        expect(sent.timezone, 'Africa/Dakar');
      },
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'ouverture directe par le lien : le magasin est relu dans la liste',
      setUp: () =>
          when(() => repo.listStores()).thenAnswer((_) async => [_store]),
      build: () => StoreFormCubit(repo, analytics, storeId: 's1'),
      act: (c) => c.load(),
      expect: () => [
        isA<StoreFormState>()
            .having((s) => s.status, 'status', StoreFormStatus.editing)
            .having((s) => s.name, 'name', 'Abidjan, Cocody'),
      ],
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'magasin absent de la liste : notFound',
      setUp: () => when(() => repo.listStores()).thenAnswer((_) async => []),
      build: () => StoreFormCubit(repo, analytics, storeId: 's1'),
      act: (c) => c.load(),
      expect: () => [
        isA<StoreFormState>().having(
          (s) => s.status,
          'status',
          StoreFormStatus.notFound,
        ),
      ],
    );

    blocTest<StoreFormCubit, StoreFormState>(
      'relecture en échec : loadFailed avec l’erreur',
      setUp: () =>
          when(() => repo.listStores()).thenThrow(const OfflineException()),
      build: () => StoreFormCubit(repo, analytics, storeId: 's1'),
      act: (c) => c.load(),
      expect: () => [
        isA<StoreFormState>()
            .having((s) => s.status, 'status', StoreFormStatus.loadFailed)
            .having((s) => s.error, 'error', const OfflineException()),
      ],
    );
  });
}
