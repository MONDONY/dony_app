// Carte « Lieux » de la fiche colis (vue expéditeur) : la mini-carte montre le
// lieu de remise avant la remise au voyageur, puis le lieu de récupération par
// le destinataire ; les deux adresses restent listées et ouvrables.
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/store_place_card.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/address_location_row.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/parcel_locations_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockExternalUrlLauncher extends Mock implements ExternalUrlLauncher {}

class _FakeUri extends Fake implements Uri {}

const _handover = AddressData(
  label: '22 Rue du Séminaire, 94550 Chevilly-Larue, France',
  lat: 48.7667,
  lng: 2.3508,
);
const _delivery = AddressData(
  label: 'ACI 2000, Bamako, Mali',
  lat: 12.6362,
  lng: -8.0121,
);

BidModel _bid(
  String status, {
  AddressData? handover = _handover,
  AddressData? delivery = _delivery,
  StoreModel? departureStore,
  StoreModel? arrivalStore,
}) => BidModel(
  departureStore: departureStore,
  arrivalStore: arrivalStore,
  id: 'bid-001',
  announcementId: 'ann-001',
  senderId: 'sender-001',
  status: status,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  handoverAddress: handover,
  deliveryAddress: delivery,
);

Widget _host(BidModel bid) => MaterialApp(
  home: Scaffold(
    body: SingleChildScrollView(child: ParcelLocationsCard(bid: bid)),
  ),
);

AddressData _mapped(WidgetTester tester) => tester
    .widget<AddressPointMiniMap>(find.byType(AddressPointMiniMap))
    .address;

void main() {
  setUpAll(() => registerFallbackValue(_FakeUri()));

  testWidgets('avant la remise : carte sur le lieu de remise, deux adresses', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_bid('ACCEPTED')));

    expect(_mapped(tester), _handover);
    expect(find.text(_handover.label), findsOneWidget);
    expect(find.text(_delivery.label), findsOneWidget);
    expect(find.text('Étape en cours'), findsOneWidget);
    expect(find.text("À l'arrivée"), findsOneWidget);
  });

  testWidgets('après la remise : carte sur le lieu de récupération', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_bid('IN_TRANSIT')));

    expect(_mapped(tester), _delivery);
    expect(find.text(_handover.label), findsOneWidget);
    expect(find.text('Remis'), findsOneWidget);
    expect(find.text('Étape en cours'), findsOneWidget);
  });

  testWidgets('colis récupéré : pastille Livré, carte sur la récupération', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_bid('COMPLETED')));

    expect(_mapped(tester), _delivery);
    expect(find.text('Livré'), findsOneWidget);
    expect(find.text('Étape en cours'), findsNothing);
  });

  testWidgets('sans adresse de récupération : seule la remise apparaît', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_bid('HANDED_OVER', delivery: null)));

    expect(_mapped(tester), _handover);
    expect(find.text(_delivery.label), findsNothing);
  });

  test('masquée pour une demande morte ou sans adresse (ancien back)', () {
    expect(ParcelLocationsCard.shouldShow(_bid('ACCEPTED')), isTrue);
    expect(ParcelLocationsCard.shouldShow(_bid('REJECTED')), isFalse);
    expect(ParcelLocationsCard.shouldShow(_bid('CANCELLED')), isFalse);
    expect(
      ParcelLocationsCard.shouldShow(
        _bid('ACCEPTED', handover: null, delivery: null),
      ),
      isFalse,
    );
  });

  testWidgets('tap sur la récupération → ouvre la carte native', (
    tester,
  ) async {
    final launcher = _MockExternalUrlLauncher();
    when(() => launcher.open(any())).thenAnswer((_) async => true);
    if (getIt.isRegistered<ExternalUrlLauncher>()) {
      getIt.unregister<ExternalUrlLauncher>();
    }
    getIt.registerSingleton<ExternalUrlLauncher>(launcher);
    addTearDown(() => getIt.unregister<ExternalUrlLauncher>());

    await tester.pumpWidget(_host(_bid('ACCEPTED')));
    await tester.tap(find.byKey(const Key('parcel-location-delivery')));
    await tester.pump();

    final uri =
        verify(() => launcher.open(captureAny())).captured.single as Uri;
    expect(uri.scheme, 'https');
    expect(uri.query, contains('12.6362'));
  });

  testWidgets('contenu seul : carte, adresses et étape en cours', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_bid('ACCEPTED')));

    expect(_mapped(tester), _handover);
    expect(find.text(_handover.label), findsOneWidget);
    expect(find.text(_delivery.label), findsOneWidget);
    expect(find.text('Étape en cours'), findsOneWidget);
  });

  group('avec un magasin', () {
    const departure = StoreModel(
      id: 's-dep',
      name: 'Épicerie Awa',
      addressLabel: '12 rue de la Paix, 75002 Paris',
      lat: 48.8686,
      lng: 2.3312,
      openNow: true,
      nextChangeLabel: "jusqu'à 19h",
      phoneE164: '+33142000000',
    );
    const arrival = StoreModel(
      id: 's-arr',
      name: 'Boutique Bamako',
      addressLabel: 'ACI 2000, Bamako',
      lat: 12.6362,
      lng: -8.0121,
    );

    testWidgets('la carte du magasin remplace la ligne de son adresse libre', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(_bid('ACCEPTED', departureStore: departure)),
      );

      expect(find.byType(StorePlaceCard), findsOneWidget);
      expect(find.text('Épicerie Awa'), findsOneWidget);
      expect(find.text("Ouvert · jusqu'à 19h"), findsOneWidget);
      // L'adresse libre du même côté n'est pas écrite deux fois.
      expect(find.byType(AddressLocationRow), findsOneWidget);
      expect(find.text(_handover.label), findsNothing);
      // L'autre côté reste une ligne d'adresse ordinaire.
      expect(find.byKey(const Key('parcel-location-delivery')), findsOneWidget);
      // La mini-carte reste.
      expect(_mapped(tester), _handover);
    });

    testWidgets('deux magasins : deux cartes, étape en cours sur la remise', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          _bid('ACCEPTED', departureStore: departure, arrivalStore: arrival),
        ),
      );

      expect(find.byType(StorePlaceCard), findsNWidgets(2));
      expect(find.text('Remise du colis'), findsOneWidget);
      expect(find.text('Étape en cours'), findsOneWidget);
      expect(find.text("À l'arrivée"), findsOneWidget);
    });

    testWidgets(
      'lieux_tile_shows_open_now_and_buttons_only_with_phone : Appeler '
      'seulement chez le magasin qui a un téléphone',
      (tester) async {
        await tester.pumpWidget(
          _host(
            _bid('ACCEPTED', departureStore: departure, arrivalStore: arrival),
          ),
        );

        expect(find.byKey(const Key('store-place-route')), findsNWidgets(2));
        expect(find.byKey(const Key('store-place-call')), findsOneWidget);
      },
    );

    testWidgets('magasin sans adresse libre : la mini-carte suit le magasin', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          _bid(
            'ACCEPTED',
            handover: null,
            delivery: null,
            departureStore: departure,
          ),
        ),
      );

      expect(_mapped(tester).lat, 48.8686);
      expect(find.byType(StorePlaceCard), findsOneWidget);
    });

    test('un magasin suffit à montrer la carte', () {
      expect(
        ParcelLocationsCard.shouldShow(
          _bid(
            'ACCEPTED',
            handover: null,
            delivery: null,
            departureStore: departure,
          ),
        ),
        isTrue,
      );
      expect(
        ParcelLocationsCard.shouldShow(
          _bid('CANCELLED', departureStore: departure),
        ),
        isFalse,
      );
    });
  });
}
