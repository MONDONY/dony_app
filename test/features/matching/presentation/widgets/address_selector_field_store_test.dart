import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/presentation/widgets/address_selector_field.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _l = lookupAppLocalizations(AppL10n.fr);

const _hours = StoreHoursModel({
  'tuesday': [StoreHoursRange(open: '10:00', close: '19:00')],
  'wednesday': [StoreHoursRange(open: '10:00', close: '19:00')],
  'thursday': [StoreHoursRange(open: '10:00', close: '19:00')],
});

const _paris18 = StoreModel(
  id: 's-paris',
  name: 'Magasin de Paris 18e',
  addressLabel: '12 rue Marcadet',
  openingHours: _hours,
  lat: 48.89,
  lng: 2.35,
);

void main() {
  Future<List<AddressData?>> pump(
    WidgetTester tester, {
    AddressData? value,
    bool locked = false,
    String? lockedMessage,
  }) async {
    final changes = <AddressData?>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AddressSelectorField(
            type: AddressSelectorType.remise,
            value: value,
            onChanged: changes.add,
            locked: locked,
            lockedMessage: lockedMessage,
          ),
        ),
      ),
    );
    await tester.pump();
    return changes;
  }

  testWidgets('magasin choisi : nom, adresse et horaires du magasin', (
    tester,
  ) async {
    await pump(tester, value: StoreAddressData(_paris18));
    expect(find.text('Magasin de Paris 18e'), findsOneWidget);
    expect(find.textContaining('12 rue Marcadet'), findsOneWidget);
    expect(find.textContaining('10h'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'store'),
      findsOneWidget,
    );
  });

  testWidgets('adresse libre : affichage d’hier, sans magasin', (tester) async {
    await pump(
      tester,
      value: const AddressData(label: '8 rue Oberkampf', lat: 1, lng: 2),
    );
    expect(find.text('8 rue Oberkampf'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'store'),
      findsNothing,
    );
  });

  testWidgets('locked_store_shows_message_and_disables_change', (tester) async {
    await pump(
      tester,
      value: StoreAddressData(_paris18),
      locked: true,
      lockedMessage: _l.tripStoreLockedDeparture,
    );
    expect(find.text(_l.tripStoreLockedDeparture), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is DonyIcon && w.name == 'lock'),
      findsOneWidget,
    );

    // Toucher la carte n'ouvre plus la feuille d'adresse.
    await tester.tap(find.text('Magasin de Paris 18e'));
    await tester.pumpAndSettle();
    expect(find.text(_l.addressPickupSheetTitle), findsNothing);
  });
}
