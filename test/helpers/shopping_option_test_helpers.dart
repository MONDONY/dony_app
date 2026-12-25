// Option « Je reçois des achats en ligne » dans les tests : réglage type,
// dépôts simulés et cubits enregistrés dans `getIt`.
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/pickup_addresses/bloc/pickup_address_bloc.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/shopping/bloc/shopping_option_draft_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_option_form_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_trip_option_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:mocktail/mocktail.dart';

import 'shopping_consent_test_helpers.dart';

export 'shopping_consent_test_helpers.dart'
    show
        MockPickupAddressRepository,
        MockShoppingRepository,
        deliveryPhoneField,
        deliveryPhoneText,
        setPhoneHidden;

class MockAnalyticsService extends Mock implements AnalyticsService {}

/// Réglage complet : adresse et nom connus, 5 kg par commande.
const readyShoppingOption = TripShoppingOption(
  enabled: true,
  maxKg: 5,
  pickupAddressId: 'addr-1',
  address: ShoppingReceptionAddress(
    label: 'Maison',
    street: '24 rue des Pyrénées',
    postalCode: '75020',
    city: 'Paris',
    country: 'FR',
    recipientName: 'Moussa Koné',
  ),
  recipientName: 'Moussa Koné',
);

typedef ShoppingOptionFakes = ({
  MockShoppingRepository shopping,
  MockPickupAddressRepository addresses,
  MockAnalyticsService analytics,
});

/// Enregistre dans `getIt` les cubits de l'option, avec un carnet de deux
/// adresses (« Maison » par défaut, « Bureau »). `saveTripOption` rend ce qu'il
/// reçoit.
ShoppingOptionFakes registerShoppingOptionFakes({
  MockShoppingRepository? shopping,
}) {
  registerFallbackValue(const TripShoppingOption());
  final repository = shopping ?? MockShoppingRepository();
  final addresses = MockPickupAddressRepository();
  final analytics = MockAnalyticsService();
  when(
    () => analytics.logEvent(any(), properties: any(named: 'properties')),
  ).thenAnswer((_) async {});
  when(
    () => addresses.getAll(),
  ).thenAnswer((_) async => const [officeAddress, consentHomeAddress]);
  when(
    () => repository.saveTripOption(any(), any()),
  ).thenAnswer((i) async => i.positionalArguments[1] as TripShoppingOption);
  void replace<T extends Object>(T Function() factory) {
    if (getIt.isRegistered<T>()) getIt.unregister<T>();
    getIt.registerFactory<T>(factory);
  }

  replace<ShoppingTripOptionCubit>(() => ShoppingTripOptionCubit(repository));
  replace<ShoppingOptionDraftCubit>(
    () => ShoppingOptionDraftCubit(repository, analytics),
  );
  replace<ShoppingOptionFormCubit>(
    () => ShoppingOptionFormCubit(repository, addresses, analytics),
  );
  replace<PickupAddressBloc>(() => PickupAddressBloc(addresses));
  return (shopping: repository, addresses: addresses, analytics: analytics);
}

/// Deuxième adresse du carnet simulé.
const officeAddress = PickupAddress(
  id: 'addr-2',
  label: 'Bureau',
  street: '8 avenue de France',
  postalCode: '75013',
  city: 'Paris',
  country: 'FR',
  isDefault: false,
);
