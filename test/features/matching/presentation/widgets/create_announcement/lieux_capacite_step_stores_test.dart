// Étape « Lieux et capacité » d'un trajet de société (maquette 6) : magasins
// passés aux deux champs d'adresse, côté figé après un refus du serveur,
// « Voyageur du trajet » entre les lieux et la capacité, mesure du magasin
// choisi. Pour tout autre compte, l'étape reste celle d'avant.
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/matching/bloc/announcement_form_bloc.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/presentation/widgets/address_selector_field.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/lieux_capacite_step.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/mock_analytics_backend.dart';

final _l = lookupAppLocalizations(AppL10n.fr);

const _paris18 = StoreModel(
  id: 's-paris',
  name: 'Magasin de Paris 18e',
  addressLabel: '12 rue Marcadet',
);

void main() {
  Future<void> pump(
    WidgetTester tester, {
    List<StoreModel> stores = const [],
    AddressData? pickup,
    bool departureLocked = false,
    Widget? carrierField,
    void Function(AddressData?)? onPickupChanged,
    VoidCallback? onPickupStoreChosen,
  }) async {
    tester.view.physicalSize = const Size(390, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<AnnouncementFormBloc>(
            create: (_) => AnnouncementFormBloc(
              analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
            ),
            child: SingleChildScrollView(
              child: LieuxCapaciteStep(
                initialPickupAddress: pickup,
                onPickupSaved: (_) {},
                onDeliverySaved: (_) {},
                onPickupChanged: onPickupChanged ?? (_) {},
                onDeliveryChanged: (_) {},
                stores: stores,
                departureStoreLocked: departureLocked,
                onPickupStoreChosen: onPickupStoreChosen,
                carrierField: carrierField,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('autre compte : ni magasin ni voyageur, étape d’avant', (
    tester,
  ) async {
    await pump(tester);
    for (final field in tester.widgetList<AddressSelectorField>(
      find.byType(AddressSelectorField),
    )) {
      expect(field.stores, isEmpty);
      expect(field.locked, isFalse);
    }
    expect(find.text(_l.tripStoreLockedDeparture), findsNothing);
  });

  testWidgets('société : magasins passés aux deux feuilles, voyageur entre '
      'les lieux et la capacité', (tester) async {
    await pump(
      tester,
      stores: const [_paris18],
      carrierField: const Text('champ voyageur'),
    );
    final fields = tester
        .widgetList<AddressSelectorField>(find.byType(AddressSelectorField))
        .toList();
    expect(fields, hasLength(2));
    expect(fields.every((f) => f.stores.single.id == 's-paris'), isTrue);

    final carrierTop = tester.getTopLeft(find.text('champ voyageur')).dy;
    expect(
      carrierTop,
      greaterThan(tester.getTopLeft(find.byType(AddressSelectorField).last).dy),
    );
    expect(
      carrierTop,
      lessThan(
        tester
            .getTopLeft(find.text(_l.tripPublishCapacityAvailableLabel).first)
            .dy,
      ),
    );
  });

  testWidgets('départ figé : message sous le magasin', (tester) async {
    await pump(
      tester,
      stores: const [_paris18],
      pickup: StoreAddressData(_paris18),
      departureLocked: true,
    );
    expect(find.text(_l.tripStoreLockedDeparture), findsOneWidget);
    expect(
      tester
          .widget<AddressSelectorField>(find.byType(AddressSelectorField).first)
          .locked,
      isTrue,
    );
  });

  testWidgets('magasin choisi : remonté et mesuré ; adresse libre : non', (
    tester,
  ) async {
    final changes = <AddressData?>[];
    var chosen = 0;
    await pump(
      tester,
      stores: const [_paris18],
      onPickupChanged: changes.add,
      onPickupStoreChosen: () => chosen++,
    );
    final field = tester.widget<AddressSelectorField>(
      find.byType(AddressSelectorField).first,
    );
    field.onChanged(StoreAddressData(_paris18));
    field.onChanged(const AddressData(label: 'Ailleurs', lat: 1, lng: 2));
    expect(storeIdOf(changes.first), 's-paris');
    expect(chosen, 1);
  });
}
