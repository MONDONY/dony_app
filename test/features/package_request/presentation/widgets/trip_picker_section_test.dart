import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/package_request/presentation/widgets/trip_picker_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/l10n_test_helpers.dart';

class MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

AnnouncementModel _announcement({
  required String id,
  required String status,
  required String departureCity,
  required String arrivalCity,
  DateTime? departureDate,
  double availableKg = 20,
  String currency = 'EUR',
  String? departureCountryCode,
  String? arrivalCountryCode,
  String? capacityUnit,
}) => AnnouncementModel(
  id: id,
  departureCountryCode: departureCountryCode,
  arrivalCountryCode: arrivalCountryCode,
  capacityUnit: capacityUnit,
  currency: currency,
  travelerId: 'trav-1',
  departureCity: departureCity,
  arrivalCity: arrivalCity,
  departureDate: departureDate ?? DateTime(2026, 9),
  availableKg: availableKg,
  totalKg: 23,
  pricePerKg: 7,
  status: status,
  transportMode: TransportMode.plane,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  acceptedPaymentMethods: const {
    BidPaymentMethod.stripe,
    BidPaymentMethod.cash,
  },
);

late MockAnnouncementRepository announcementRepo;

Widget _harness(Widget child) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(body: child),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
  });

  setUp(() {
    announcementRepo = MockAnnouncementRepository();
    if (getIt.isRegistered<AnnouncementRepository>()) {
      getIt.unregister<AnnouncementRepository>();
    }
    getIt.registerFactory<AnnouncementRepository>(() => announcementRepo);
  });

  tearDown(() {
    if (getIt.isRegistered<AnnouncementRepository>()) {
      getIt.unregister<AnnouncementRepository>();
    }
  });

  testWidgets(
    'shows only ACTIVE trips matching corridor, date window and capacity',
    (tester) async {
      when(() => announcementRepo.getMyAnnouncements()).thenAnswer(
        (_) async => (
          announcements: [
            _announcement(
              id: 'a1',
              status: 'ACTIVE',
              departureCity: 'Paris',
              arrivalCity: 'Dakar',
            ),
            _announcement(
              id: 'a2',
              status: 'COMPLETED',
              departureCity: 'Paris',
              arrivalCity: 'Dakar',
            ),
            _announcement(
              id: 'a3',
              status: 'ACTIVE',
              departureCity: 'Lyon',
              arrivalCity: 'Dakar',
            ),
          ],
          totalElements: 3,
        ),
      );

      await tester.pumpWidget(
        _harness(
          TripPickerSection(
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            desiredDate: DateTime(2026, 9),
            dateToleranceDays: 3,
            weightKg: 10,
            onSelected: (_) {},
            onCreateDedicated: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('trip-tile-0')), findsOneWidget);
      expect(find.text('Vos trajets compatibles'), findsOneWidget);
    },
  );

  testWidgets('tapping a trip tile calls onSelected with the announcement', (
    tester,
  ) async {
    when(() => announcementRepo.getMyAnnouncements()).thenAnswer(
      (_) async => (
        announcements: [
          _announcement(
            id: 'a1',
            status: 'ACTIVE',
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
          ),
        ],
        totalElements: 1,
      ),
    );

    AnnouncementModel? selected;
    await tester.pumpWidget(
      _harness(
        TripPickerSection(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          desiredDate: DateTime(2026, 9),
          dateToleranceDays: 3,
          weightKg: 10,
          onSelected: (ann) => selected = ann,
          onCreateDedicated: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('trip-tile-select-inkwell')));
    await tester.pumpAndSettle();

    expect(selected?.id, 'a1');
  });

  testWidgets(
    'tapping "Créer un nouveau trajet" calls onCreateDedicated, not navigation',
    (tester) async {
      when(() => announcementRepo.getMyAnnouncements()).thenAnswer(
        (_) async => (announcements: <AnnouncementModel>[], totalElements: 0),
      );

      var createTapped = false;
      await tester.pumpWidget(
        _harness(
          TripPickerSection(
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            desiredDate: DateTime(2026, 9),
            dateToleranceDays: 3,
            weightKg: 10,
            onSelected: (_) {},
            onCreateDedicated: () => createTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Créer un nouveau trajet'));
      await tester.pump();

      expect(createTapped, isTrue);
    },
  );

  testWidgets(
    'échec réseau → message d\'erreur + Réessayer, pas la fausse liste vide',
    (tester) async {
      when(
        () => announcementRepo.getMyAnnouncements(),
      ).thenThrow(Exception('network down'));

      await tester.pumpWidget(
        _harness(
          TripPickerSection(
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            desiredDate: DateTime(2026, 9),
            dateToleranceDays: 3,
            weightKg: 10,
            onSelected: (_) {},
            onCreateDedicated: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sans le garde-fou, l'écran vide affiche "Aucun de vos trajets ne
      // correspond" — indiscernable pour l'utilisateur d'un vrai échec réseau.
      expect(find.text('Aucun de vos trajets ne correspond'), findsNothing);
      expect(find.text('Impossible de charger vos trajets'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
    },
  );

  testWidgets(
    '"Réessayer" relance le chargement et affiche la liste en cas de succès',
    (tester) async {
      var callCount = 0;
      when(() => announcementRepo.getMyAnnouncements()).thenAnswer((_) async {
        callCount++;
        if (callCount == 1) throw Exception('network down');
        return (
          announcements: [
            _announcement(
              id: 'a1',
              status: 'ACTIVE',
              departureCity: 'Paris',
              arrivalCity: 'Dakar',
            ),
          ],
          totalElements: 1,
        );
      });

      await tester.pumpWidget(
        _harness(
          TripPickerSection(
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            desiredDate: DateTime(2026, 9),
            dateToleranceDays: 3,
            weightKg: 10,
            onSelected: (_) {},
            onCreateDedicated: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Impossible de charger vos trajets'), findsOneWidget);

      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();

      expect(find.text('Impossible de charger vos trajets'), findsNothing);
      expect(find.byKey(const Key('trip-tile-0')), findsOneWidget);
    },
  );

  testWidgets(
    'changement de desiredDate après montage recharge la liste des trajets',
    (tester) async {
      when(() => announcementRepo.getMyAnnouncements()).thenAnswer(
        (_) async => (
          announcements: [
            // Ne matche que la fenêtre du 1er septembre, pas celle du 1er juin.
            _announcement(
              id: 'a1',
              status: 'ACTIVE',
              departureCity: 'Paris',
              arrivalCity: 'Dakar',
            ),
          ],
          totalElements: 1,
        ),
      );

      Widget build(DateTime desiredDate) => _harness(
        TripPickerSection(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          desiredDate: desiredDate,
          dateToleranceDays: 3,
          weightKg: 10,
          onSelected: (_) {},
          onCreateDedicated: () {},
        ),
      );

      await tester.pumpWidget(build(DateTime(2026, 6)));
      await tester.pumpAndSettle();
      // Hors fenêtre (juin vs trajet en septembre) : aucun trajet compatible.
      expect(find.byKey(const Key('trip-tile-0')), findsNothing);

      await tester.pumpWidget(build(DateTime(2026, 9)));
      await tester.pumpAndSettle();
      // Même widget, nouvelle desiredDate → didUpdateWidget recharge et le
      // trajet de septembre apparaît désormais.
      expect(find.byKey(const Key('trip-tile-0')), findsOneWidget);
    },
  );

  // Le prix proposé est accepté dans la devise de la demande et copié tel quel
  // sur le fil : un trajet d'une autre devise ferait de 50 000 XOF un séquestre
  // de 50 000 EUR. Le serveur le refuse ; l'écran ne le propose plus.
  testWidgets(
    'avec une devise, seuls les trajets de cette devise sont listés',
    (tester) async {
      when(() => announcementRepo.getMyAnnouncements()).thenAnswer(
        (_) async => (
          announcements: [
            _announcement(
              id: 'eur',
              status: 'ACTIVE',
              departureCity: 'Paris',
              arrivalCity: 'Abidjan',
            ),
            _announcement(
              id: 'xof',
              status: 'ACTIVE',
              departureCity: 'Paris',
              arrivalCity: 'Abidjan',
              currency: 'XOF',
            ),
          ],
          totalElements: 2,
        ),
      );

      await tester.pumpWidget(
        _harness(
          TripPickerSection(
            departureCity: 'Paris',
            arrivalCity: 'Abidjan',
            desiredDate: DateTime(2026, 9),
            dateToleranceDays: 3,
            weightKg: 10,
            currency: 'xof',
            onSelected: (_) {},
            onCreateDedicated: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('trip-tile-0')), findsOneWidget);
      expect(find.byKey(const Key('trip-tile-1')), findsNothing);
    },
  );

  testWidgets('en anglais : état vide, création et erreur traduits', (
    tester,
  ) async {
    useEnglish();
    when(() => announcementRepo.getMyAnnouncements()).thenAnswer(
      (_) async => (announcements: <AnnouncementModel>[], totalElements: 0),
    );

    await tester.pumpWidget(
      _harness(
        TripPickerSection(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          desiredDate: DateTime(2026, 9),
          dateToleranceDays: 3,
          weightKg: 10,
          onSelected: (_) {},
          onCreateDedicated: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('None of your trips match'), findsOneWidget);
    expect(
      find.text('Create a trip that matches this request'),
      findsOneWidget,
    );
    expect(find.text('Create a new trip'), findsOneWidget);
  });

  testWidgets('en anglais : erreur réseau → message et bouton traduits', (
    tester,
  ) async {
    useEnglish();
    when(
      () => announcementRepo.getMyAnnouncements(),
    ).thenThrow(Exception('network down'));

    await tester.pumpWidget(
      _harness(
        TripPickerSection(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          desiredDate: DateTime(2026, 9),
          dateToleranceDays: 3,
          weightKg: 10,
          onSelected: (_) {},
          onCreateDedicated: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Can't load your trips"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets(
    'demande sans date : aucun filtre de dates, tout trajet actif du corridor',
    (tester) async {
      when(() => announcementRepo.getMyAnnouncements()).thenAnswer(
        (_) async => (
          announcements: [
            _announcement(
              id: 'near',
              status: 'ACTIVE',
              departureCity: 'Paris',
              arrivalCity: 'Dakar',
              departureDate: DateTime(2026, 9),
            ),
            _announcement(
              id: 'far',
              status: 'ACTIVE',
              departureCity: 'Paris',
              arrivalCity: 'Dakar',
              departureDate: DateTime(2027, 3, 20),
            ),
            _announcement(
              id: 'other-corridor',
              status: 'ACTIVE',
              departureCity: 'Lyon',
              arrivalCity: 'Dakar',
            ),
          ],
          totalElements: 3,
        ),
      );

      await tester.pumpWidget(
        _harness(
          TripPickerSection(
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            desiredDate: null,
            dateToleranceDays: 0,
            weightKg: 10,
            onSelected: (_) {},
            onCreateDedicated: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('trip-tile-0')), findsOneWidget);
      expect(find.byKey(const Key('trip-tile-1')), findsOneWidget);
      expect(find.byKey(const Key('trip-tile-2')), findsNothing);
    },
  );

  group('trajet proche (une ville identique, l\'autre dans le même pays)', () {
    AnnouncementModel trip(
      String id,
      String departure,
      String arrival, {
      String to = 'SN',
    }) => _announcement(
      id: id,
      status: 'ACTIVE',
      departureCity: departure,
      arrivalCity: arrival,
      departureCountryCode: 'FR',
      arrivalCountryCode: to,
    );

    void answer(List<AnnouncementModel> trips) =>
        when(() => announcementRepo.getMyAnnouncements()).thenAnswer(
          (_) async => (announcements: trips, totalElements: trips.length),
        );

    TripPickerSection picker({
      String departureCity = 'Paris',
      String arrivalCity = 'Thiès',
      String? from = 'FR',
      String? to = 'SN',
      void Function(AnnouncementModel)? onSelected,
    }) => TripPickerSection(
      departureCity: departureCity,
      arrivalCity: arrivalCity,
      departureCountryCode: from,
      arrivalCountryCode: to,
      desiredDate: DateTime(2026, 9),
      dateToleranceDays: 3,
      weightKg: 10,
      onSelected: onSelected ?? (_) {},
      onCreateDedicated: () {},
    );

    testWidgets('proposé avec la ville qui diffère, et sélectionnable', (
      tester,
    ) async {
      answer([trip('a1', 'Paris', 'Dakar')]);
      AnnouncementModel? selected;
      await tester.pumpWidget(
        _harness(picker(onSelected: (a) => selected = a)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Arrive à Dakar, pas à Thiès'), findsOneWidget);
      await tester.tap(find.byKey(const Key('trip-tile-select-inkwell')));
      expect(selected?.id, 'a1');
    });

    testWidgets('ville de départ différente', (tester) async {
      answer([trip('a1', 'Paris', 'Dakar')]);
      await tester.pumpWidget(
        _harness(picker(departureCity: 'Lyon', arrivalCity: 'Dakar')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Départ à Paris, pas à Lyon'), findsOneWidget);
    });

    testWidgets('les trajets aux deux villes identiques passent avant', (
      tester,
    ) async {
      answer([
        trip('proche', 'Paris', 'Dakar'),
        trip('exact', 'Paris', 'Thiès'),
      ]);
      final order = <String>[];
      await tester.pumpWidget(
        _harness(picker(onSelected: (a) => order.add(a.id))),
      );
      await tester.pumpAndSettle();

      final tiles = find.byKey(const Key('trip-tile-select-inkwell'));
      expect(tiles, findsNWidgets(2));
      await tester.tap(tiles.at(0));
      await tester.tap(tiles.at(1));
      expect(order, ['exact', 'proche']);
      expect(find.textContaining('pas à'), findsOneWidget);
    });

    testWidgets(
      'trajet « Kg libre » : proposé, sa capacité n\'est pas bornée',
      (tester) async {
        answer([
          _announcement(
            id: 'a1',
            status: 'ACTIVE',
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            departureCountryCode: 'FR',
            arrivalCountryCode: 'SN',
            availableKg: 1,
            capacityUnit: 'KG_FREE',
          ),
        ]);
        await tester.pumpWidget(_harness(picker()));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('trip-tile-0')), findsOneWidget);
      },
    );

    testWidgets(
      'sans pays (ancien serveur), seul le trajet exact est proposé',
      (tester) async {
        answer([trip('a1', 'Paris', 'Dakar')]);
        await tester.pumpWidget(_harness(picker(from: null, to: null)));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('trip-tile-0')), findsNothing);
      },
    );

    testWidgets('un trajet vers un autre pays n\'est jamais proposé', (
      tester,
    ) async {
      answer([trip('a1', 'Paris', 'Abidjan', to: 'CI')]);
      await tester.pumpWidget(_harness(picker()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('trip-tile-0')), findsNothing);
    });

    testWidgets(
      'villes longues, anglais, 360 dp, texte à 130 % : rien ne déborde',
      (tester) async {
        await loadAppFonts();
        useEnglish();
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        answer([trip('a1', 'Saint-Denis', 'Bobo-Dioulasso', to: 'BF')]);
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          _harness(
            SingleChildScrollView(
              child: picker(
                departureCity: 'Saint-Denis',
                arrivalCity: 'Ouagadougou',
                to: 'BF',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.text('Arrives in Bobo-Dioulasso, not Ouagadougou'),
          findsOneWidget,
        );
      },
    );
  });
}
