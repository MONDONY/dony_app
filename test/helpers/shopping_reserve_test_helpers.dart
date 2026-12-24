import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';

/// Article de la liste, chez Zara, à 39,95 € sauf mention contraire.
ShoppingSelectionItem reserveItem(
  String name, {
  double? price = 39.95,
  String? currency = 'EUR',
  int quantity = 1,
  String? options,
}) => ShoppingSelectionItem(
  localId: 'item-${name.hashCode}-$options',
  merchantKey: 'zara',
  merchantCode: 'zara',
  merchantName: 'Zara',
  name: name,
  priceAmount: price,
  priceCurrency: price == null ? null : currency,
  productUrl: Uri.parse('https://www.zara.com/fr/${name.hashCode}.html'),
  imageSourceUrl: null,
  source: ShoppingItemSource.title,
  addedAt: DateTime(2026, 12, 20),
  quantity: quantity,
  options: options,
);

/// Robe et baskets : 75,90 €, 1,5 kg estimé.
final List<ShoppingSelectionItem> reserveList = [
  reserveItem('Robe longue plissée', options: 'Taille M'),
  reserveItem('Baskets en toile', price: 35.95, options: 'Pointure 39'),
];

ShoppingCartDraft reserveDraft(List<ShoppingSelectionItem> items) =>
    ShoppingCartDraft(
      merchantKey: 'zara',
      merchantCode: 'zara',
      merchantName: 'Zara',
      items: items,
      createdAt: DateTime(2026, 12, 20),
    );

/// Paris vers Abidjan le 5 janvier avec Moussa, carte ou espèces.
AnnouncementModel reserveTrip({
  String currency = 'EUR',
  double? price = 20,
  Set<BidPaymentMethod> methods = const {
    BidPaymentMethod.stripe,
    BidPaymentMethod.cash,
  },
  String city = 'Abidjan',
  String country = 'CI',
  double availableKg = 10,
  bool kgFree = false,
  String traveler = 'Moussa Diallo',
  bool acceptsUnverified = true,
}) => AnnouncementModel(
  id: 'trip-1',
  travelerId: 't-1',
  departureCity: 'Paris',
  arrivalCity: city,
  departureDate: DateTime(2027, 1, 5),
  availableKg: availableKg,
  totalKg: kgFree ? 0 : 20,
  capacityUnit: kgFree ? 'KG_FREE' : 'KG_LIMITED',
  // Sous grille, le serveur sert le prix affiché au NET : le total proposé
  // ajoute les frais de service (7 % de la grille de test).
  pricePerKg: price,
  pricePerKgDisplay: price,
  currency: currency,
  arrivalCountryCode: country,
  status: 'ACTIVE',
  acceptedPaymentMethods: methods,
  traveler: TravelerProfile(
    id: 't-1',
    displayName: traveler,
    acceptsUnverified: acceptsUnverified,
  ),
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

/// Awa, qui vit à Abidjan.
UserModel reserveUser({
  String country = 'CI',
  String? phone = '+2250708123456',
  String firstName = 'Awa',
  String kycStatus = 'VERIFIED',
}) => UserModel.fromJson({
  'id': 'u-1',
  'firstName': firstName,
  'lastName': 'Koné',
  'phoneNumber': phone,
  'country': country,
  'kycStatus': kycStatus,
  'status': 'ACTIVE',
  'roles': const ['SENDER'],
});

extension ReserveParcelItem on ShoppingSelectionItem {
  /// Le même article, repris d'une demande refusée.
  ShoppingSelectionItem asParcel() =>
      copyWith(localId: 'refait-bid-0-0', source: ShoppingItemSource.parcel);
}
