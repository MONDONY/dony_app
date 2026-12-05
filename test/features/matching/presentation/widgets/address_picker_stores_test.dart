import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/delivery_addresses/bloc/delivery_address_bloc.dart';
import 'package:dony/features/delivery_addresses/bloc/delivery_address_event.dart';
import 'package:dony/features/delivery_addresses/bloc/delivery_address_state.dart';
import 'package:dony/features/delivery_addresses/data/models/delivery_address.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/presentation/widgets/delivery_address_picker_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/pickup_address_picker_sheet.dart';
import 'package:dony/features/pickup_addresses/bloc/pickup_address_bloc.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockPickupBloc extends MockBloc<PickupAddressEvent, PickupAddressState>
    implements PickupAddressBloc {}

class _MockDeliveryBloc
    extends MockBloc<DeliveryAddressEvent, DeliveryAddressState>
    implements DeliveryAddressBloc {}

class _MockAutocomplete extends Mock implements AddressAutocompleteService {}

final _l = lookupAppLocalizations(AppL10n.fr);

const _home = PickupAddress(
  id: 'a1',
  label: 'Maison',
  street: '8 rue Oberkampf',
  postalCode: '75011',
  city: 'Paris',
  country: 'FR',
  latitude: 48.86,
  longitude: 2.37,
  isDefault: true,
);

const _dakar = DeliveryAddress(
  id: 'd1',
  label: 'Famille',
  street: 'Rue 10',
  city: 'Dakar',
  country: 'SN',
  latitude: 14.69,
  longitude: -17.44,
  isDefault: true,
);

const _paris18 = StoreModel(
  id: 's-paris',
  name: 'Magasin de Paris 18e',
  addressLabel: '12 rue Marcadet',
  city: 'Paris',
  country: 'FR',
  lat: 48.89,
  lng: 2.35,
  openNow: true,
  nextChangeLabel: 'jusqu’à 19h',
);

const _bamako = StoreModel(
  id: 's-bamako',
  name: 'Magasin de Bamako, Hamdallaye',
  addressLabel: 'Près du marché',
  city: 'Bamako',
  country: 'ML',
  lat: 12.63,
  lng: -8.0,
  nextChangeLabel: 'ouvre lundi, 9h',
);

void main() {
  late _MockPickupBloc pickupBloc;
  late _MockDeliveryBloc deliveryBloc;

  setUpAll(() {
    Hive.init(Directory.systemTemp.createTempSync('hive_stores_').path);
  });

  setUp(() async {
    pickupBloc = _MockPickupBloc();
    deliveryBloc = _MockDeliveryBloc();
    whenListen(
      pickupBloc,
      const Stream<PickupAddressState>.empty(),
      initialState: const PickupAddressState(
        status: PickupAddressStatus.success,
        addresses: [_home],
      ),
    );
    whenListen(
      deliveryBloc,
      const Stream<DeliveryAddressState>.empty(),
      initialState: const DeliveryAddressState(
        status: DeliveryAddressStatus.success,
        addresses: [_dakar],
      ),
    );
    getIt.registerLazySingleton<AddressAutocompleteService>(
      _MockAutocomplete.new,
    );
    await (await Hive.openBox(HiveService.userPrefsBox)).clear();
    getIt.registerLazySingleton<HiveService>(HiveService.new);
  });

  tearDown(() => getIt.reset());

  /// Ouvre la feuille de remise (ou de livraison avec [delivery]) depuis un
  /// bouton ; la liste rendue reçoit la valeur du `pop`.
  Future<List<AddressData?>> open(
    WidgetTester tester, {
    List<StoreModel> stores = const [],
    AddressData? current,
    bool delivery = false,
  }) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final results = <AddressData?>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => results.add(
                await showModalBottomSheet<AddressData>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => delivery
                      ? BlocProvider<DeliveryAddressBloc>.value(
                          value: deliveryBloc,
                          child: DeliveryAddressPickerSheet(
                            current: current,
                            stores: stores,
                          ),
                        )
                      : BlocProvider<PickupAddressBloc>.value(
                          value: pickupBloc,
                          child: PickupAddressPickerSheet(
                            current: current,
                            stores: stores,
                          ),
                        ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return results;
  }

  Finder confirm() => find.text(_l.addressConfirmButton);

  testWidgets(
    'picker_shows_my_stores_section_only_for_company_and_when_available',
    (tester) async {
      // Compte sans magasin (particulier, fonction absente) : feuille d'hier.
      await open(tester);
      expect(find.text(_l.companyStoresTitle), findsNothing);
      expect(find.text(_l.addressSavedAddressesHeader), findsOneWidget);
      expect(find.text('Maison'), findsOneWidget);

      // Société avec magasins : la section s'ajoute, les adresses restent.
      await tester.pumpWidget(const SizedBox());
      await open(tester, stores: const [_paris18, _bamako]);
      expect(find.text(_l.companyStoresTitle), findsOneWidget);
      expect(find.text('Magasin de Paris 18e'), findsOneWidget);
      expect(find.text('Magasin de Bamako, Hamdallaye'), findsOneWidget);
      expect(find.text(_l.addressSavedAddressesHeader), findsOneWidget);
      expect(find.text('Maison'), findsOneWidget);
      // En tête : avant les adresses enregistrées.
      expect(
        tester.getTopLeft(find.text(_l.companyStoresTitle)).dy,
        lessThan(tester.getTopLeft(find.text('Maison')).dy),
      );
    },
  );

  testWidgets('feuille de livraison : même section « Mes magasins »', (
    tester,
  ) async {
    await open(tester, delivery: true);
    expect(find.text(_l.companyStoresTitle), findsNothing);

    await tester.pumpWidget(const SizedBox());
    final results = await open(tester, delivery: true, stores: const [_bamako]);
    expect(find.text(_l.companyStoresTitle), findsOneWidget);
    await tester.tap(find.text('Magasin de Bamako, Hamdallaye'));
    await tester.pumpAndSettle();
    await tester.tap(confirm());
    await tester.pumpAndSettle();
    expect(results.single, isA<StoreAddressData>());
    expect(storeIdOf(results.single), 's-bamako');
  });

  testWidgets('picker_selection_fills_address_and_shows_open_now', (
    tester,
  ) async {
    final results = await open(tester, stores: const [_paris18, _bamako]);

    // Ouvert ou fermé, dit en tête de la ligne avec le prochain changement.
    expect(
      find.textContaining(_l.storeStatusOpenNext('jusqu’à 19h')),
      findsOneWidget,
    );
    expect(
      find.textContaining(_l.storeStatusClosedNext('ouvre lundi, 9h')),
      findsOneWidget,
    );

    await tester.tap(find.text('Magasin de Paris 18e'));
    await tester.pumpAndSettle();
    await tester.tap(confirm());
    await tester.pumpAndSettle();

    final picked = results.single;
    expect(picked, isA<StoreAddressData>());
    expect(picked!.label, '12 rue Marcadet');
    expect(picked.lat, 48.89);
    expect(picked.lng, 2.35);
    expect((picked as StoreAddressData).store.name, 'Magasin de Paris 18e');
  });

  testWidgets('magasin déjà choisi : coché à la réouverture, rendu tel quel', (
    tester,
  ) async {
    final results = await open(
      tester,
      stores: const [_paris18, _bamako],
      current: StoreAddressData(_paris18),
    );
    // L'adresse par défaut n'est pas cochée à la place du magasin.
    await tester.tap(confirm());
    await tester.pumpAndSettle();
    expect(storeIdOf(results.single), 's-paris');
  });

  testWidgets('une adresse touchée après un magasin redevient une adresse', (
    tester,
  ) async {
    final results = await open(tester, stores: const [_paris18]);
    await tester.tap(find.text('Magasin de Paris 18e'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maison'));
    await tester.pumpAndSettle();
    await tester.tap(confirm());
    await tester.pumpAndSettle();
    expect(results.single, isNot(isA<StoreAddressData>()));
    expect(results.single!.label, startsWith('Maison'));
  });
}
