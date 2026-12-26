// Colis achat en ligne vus par l'expéditeur dans les tests de la fiche :
// adresse de réception, commandes, réception du voyageur.
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_supplement.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';

/// Adresse de réception servie par le back une fois le colis accepté.
const shoppingTestAddress = ShoppingReceptionAddress(
  label: 'Maison',
  street: '24 rue des Pyrénées',
  extra: 'Bât. B, 3e étage',
  postalCode: '75020',
  city: 'Paris',
  country: 'FR',
  recipientName: 'Moussa Koné',
);

/// La même, avec le numéro que le voyageur donne pour la livraison.
const shoppingTestAddressWithPhone = ShoppingReceptionAddress(
  label: 'Maison',
  street: '24 rue des Pyrénées',
  extra: 'Bât. B, 3e étage',
  postalCode: '75020',
  city: 'Paris',
  country: 'FR',
  recipientName: 'Moussa Koné',
  phone: '+33700000000',
);

/// Commande enregistrée par l'expéditeur.
ShoppingOrder shoppingTestOrder({
  String id = 'order-1',
  String orderNumber = 'ZR48201937',
  double amount = 79.9,
  String currency = 'EUR',
  DateTime? expectedDeliveryDate,
  String? trackingUrl,
  String? captureUrl,
  DateTime? orderedAt,
}) => ShoppingOrder(
  id: id,
  orderNumber: orderNumber,
  amount: amount,
  currency: currency,
  expectedDeliveryDate: expectedDeliveryDate,
  trackingUrl: trackingUrl,
  captureUrl: captureUrl,
  orderedAt: orderedAt,
);

/// Bloc `shopping` d'un achat en ligne accepté.
ShoppingView shoppingTestView({
  ShoppingState state = ShoppingState.consented,
  String merchantName = 'Zara',
  String? merchantCode = 'zara',
  ShoppingReceptionAddress? receptionAddress = shoppingTestAddress,
  List<ShoppingOrder> orders = const [],
  ShoppingReception? reception,
  String? cartUrl,
  List<ShoppingItem> items = const [],
  DateTime? expectedDeliveryDate,
  ShoppingNextTrip? nextTrip,
  DateTime? orderBefore,
}) => ShoppingView(
  state: state,
  merchantCode: merchantCode,
  merchantName: merchantName,
  expectedDeliveryDate: expectedDeliveryDate ?? DateTime(2026, 12, 15),
  consentGiven: true,
  receptionAddress: receptionAddress,
  orders: orders,
  reception: reception,
  cartUrl: cartUrl,
  nextTrip: nextTrip,
  orderBefore: orderBefore,
  items: items,
  cartCaptureUrl: 'https://cdn.test/bids/sender-1/panier.jpg?sig=1',
);

/// Article de la sélection, tel que le back le sert.
ShoppingItem shoppingTestItem({
  String id = 'item-1',
  int position = 0,
  String name = 'Robe en lin',
  double? priceAmount = 49.9,
  String? priceCurrency = 'EUR',
  String productUrl = 'https://shop.example/p/1',
  String? imageUrl = 'https://cdn.test/items/item-1.jpg?sig=1',
  int quantity = 1,
  String? options,
}) => ShoppingItem(
  id: id,
  position: position,
  name: name,
  priceAmount: priceAmount,
  priceCurrency: priceCurrency,
  productUrl: Uri.parse(productUrl),
  imageUrl: imageUrl,
  quantity: quantity,
  options: options,
);

/// Colis achat en ligne de l'expéditeur `sender-1`, voyageur Moussa.
BidModel shoppingTestBid({
  String id = 'bid-shop-1',
  String? senderName = 'Awa Diop',
  String status = 'ACCEPTED',
  ShoppingView? shopping,
  bool withShopping = true,
  String parcelKind = 'SHOPPING',
  String? travelerName = 'Moussa Koné',
  bool travelerPhoneAvailable = true,
  double? parcelValue = 79.9,
  String? parcelValueCurrency = 'EUR',
  String currency = 'EUR',
  BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
  DateTime? departureDate,
  DateTime? arrivalDate,
  String? arrivalTime,
  String? trackingNumber = 'DON-K4P8TR2M',
  String? confirmationCode,
  DateTime? handoverDeadline,
  bool supplementRequestAllowed = false,
  double weightKg = 2,
  bool voyageurConfirmed = false,
  BidSupplement? supplement,
  bool recipientIsSender = false,
}) => BidModel(
  recipientIsSender: recipientIsSender,
  id: id,
  announcementId: 'ann-1',
  senderId: 'sender-1',
  senderName: senderName,
  travelerId: 'traveler-1',
  travelerName: travelerName,
  travelerPhoneAvailable: travelerPhoneAvailable,
  status: status,
  paymentMethod: paymentMethod,
  weightKg: weightKg,
  supplementRequestAllowed: supplementRequestAllowed,
  voyageurConfirmed: voyageurConfirmed,
  supplement: supplement,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: departureDate ?? DateTime(2030, 1, 10),
  arrivalDate: arrivalDate,
  arrivalTime: arrivalTime,
  trackingNumber: trackingNumber,
  confirmationCode: confirmationCode,
  handoverDeadline: handoverDeadline,
  parcelValue: parcelValue,
  parcelValueCurrency: parcelValueCurrency,
  currency: currency,
  parcelKind: parcelKind,
  shopping: withShopping ? (shopping ?? shoppingTestView()) : null,
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);
