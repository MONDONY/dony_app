// Feuille d'accord de réception d'un achat en ligne dans les tests d'écran :
// dépôts simulés enregistrés dans `getIt`, et gestes pour la remplir.
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/pickup_addresses/bloc/pickup_address_bloc.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/pickup_addresses/data/repositories/pickup_address_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_consent_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/presentation/shopping_consent_guard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';

class MockShoppingRepository extends Mock implements ShoppingRepository {}

class MockPickupAddressRepository extends Mock
    implements PickupAddressRepository {}

class _MockHiveService extends Mock implements HiveService {}

class _MockBox extends Mock implements Box<dynamic> {}

/// Règle « Masquer mon numéro » (Réglages › Confidentialité) sur l'appareil.
void setPhoneHidden({required bool hidden}) {
  final hive = _MockHiveService();
  final box = _MockBox();
  when(() => hive.userPrefs).thenReturn(box);
  when(
    () => box.get(
      HiveService.kHidePhoneNumber,
      defaultValue: any(named: 'defaultValue'),
    ),
  ).thenReturn(hidden);
  if (getIt.isRegistered<HiveService>()) getIt.unregister<HiveService>();
  getIt.registerSingleton<HiveService>(hive);
}

/// Champ « Numéro à appeler pour la livraison ».
final deliveryPhoneField = find.descendant(
  of: find.byKey(const Key('shopping-consent-phone')),
  matching: find.byType(EditableText),
);

/// Ce que contient [deliveryPhoneField].
String deliveryPhoneText(WidgetTester tester) =>
    tester.widget<EditableText>(deliveryPhoneField).controller.text;

/// Titre de la feuille d'accord (français).
final consentSheetTitle = find.text('Où voulez-vous recevoir ce colis ?');

/// Adresse par défaut du carnet simulé.
const consentHomeAddress = PickupAddress(
  id: 'addr-1',
  label: 'Maison',
  street: '24 rue des Pyrénées',
  postalCode: '75020',
  city: 'Paris',
  country: 'FR',
  isDefault: true,
);

/// Enregistre dans `getIt` le dépôt shopping, le cubit de l'accord et le
/// carnet d'adresses (une adresse), et vide la mémoire de session de la
/// garde. Rend le dépôt shopping, pour vérifier l'envoi de l'accord.
MockShoppingRepository registerShoppingConsentFakes() {
  resetShoppingConsentMemory();
  registerFallbackValue(const ReceptionConsentInput(recipientName: 'x'));
  final shopping = MockShoppingRepository();
  final addresses = MockPickupAddressRepository();
  when(() => shopping.recordConsent(any(), any())).thenAnswer((_) async {});
  when(
    () => addresses.getAll(),
  ).thenAnswer((_) async => const [consentHomeAddress]);
  void replace<T extends Object>(T Function() factory) {
    if (getIt.isRegistered<T>()) getIt.unregister<T>();
    getIt.registerFactory<T>(factory);
  }

  if (getIt.isRegistered<ShoppingRepository>()) {
    getIt.unregister<ShoppingRepository>();
  }
  getIt.registerSingleton<ShoppingRepository>(shopping);
  replace<ShoppingConsentCubit>(() => ShoppingConsentCubit(shopping));
  replace<PickupAddressBloc>(() => PickupAddressBloc(addresses));
  return shopping;
}

/// Laisse passer les animations (ouverture et fermeture de feuille) sans
/// attendre la fin d'un indicateur de chargement, qui tourne tant que la
/// réponse simulée ne vient pas.
Future<void> settleSheet(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Remplit la feuille ouverte (adresse du carnet, nom, case) et confirme.
Future<void> completeConsentSheet(
  WidgetTester tester, {
  String name = 'Moussa Koné',
}) async {
  Future<void> tapVisible(Finder finder) async {
    await tester.ensureVisible(finder);
    await settleSheet(tester);
    await tester.tap(finder);
    await settleSheet(tester);
  }

  await settleSheet(tester);

  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('shopping-consent-name')),
      matching: find.byType(EditableText),
    ),
    name,
  );
  await tester.pump();
  await tapVisible(find.byKey(const Key('shopping-consent-accept')));
  await tapVisible(find.byKey(const Key('shopping-consent-confirm')));
}

/// Ferme la feuille par la croix de l'en-tête.
Future<void> closeConsentSheet(WidgetTester tester) async {
  await settleSheet(tester);
  await tester.tap(find.byTooltip('Fermer'));
  await settleSheet(tester);
}

/// Bloc `shopping` d'une demande d'achat en ligne reçue par le voyageur.
ShoppingView shoppingViewForTest({bool consentGiven = false}) => ShoppingView(
  state: consentGiven ? ShoppingState.consented : ShoppingState.awaitingConsent,
  merchantName: 'Zara',
  expectedDeliveryDate: DateTime(2026, 12, 15),
  consentGiven: consentGiven,
  cartCaptureUrl: 'https://cdn.test/bids/s1/panier.jpg?sig=1',
);

/// [bid] devenu achat en ligne (accord donné ou non).
BidModel asShoppingBid(
  BidModel bid, {
  bool consentGiven = false,
  ShoppingView? shopping,
}) {
  final json = bid.toJson()
    ..['parcelKind'] = 'SHOPPING'
    ..['shopping'] =
        (shopping ?? shoppingViewForTest(consentGiven: consentGiven)).toJson();
  return BidModel.fromJson(json);
}
