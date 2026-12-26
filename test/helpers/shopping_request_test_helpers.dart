// « Votre demande » : fils de négociation d'un achat en ligne, vus par le
// client `u-1`, avec le voyageur `t-1` (Moussa).
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';

import 'shopping_fiche_test_helpers.dart';

const requestProposal = BidNegotiationMessage(
  id: 'm1',
  kind: BidNegotiationMessageKind.proposal,
  authorId: 'u-1',
  proposedGrossEur: 32.1,
);

BidNegotiationMessage requestCounter(
  String author,
  double price, {
  String? body,
}) => BidNegotiationMessage(
  id: 'm2',
  kind: BidNegotiationMessageKind.counter,
  authorId: author,
  proposedGrossEur: price,
  body: body,
);

const requestAccept = BidNegotiationMessage(
  id: 'm8',
  kind: BidNegotiationMessageKind.accept,
  authorId: 't-1',
);

BidNegotiationMessage requestReject(String author, {String? body}) =>
    BidNegotiationMessage(
      id: 'm9',
      kind: BidNegotiationMessageKind.reject,
      authorId: author,
      body: body,
    );

BidNegotiation requestThread({
  String status = 'NEGOTIATING',
  String role = 'SENDER',
  bool shopping = true,
  bool myTurn = false,
  bool canCounter = true,
  double gross = 32.1,
  double? fee = 2.1,
  double? net,
  String? traveler = 'Moussa Diallo',
  BidPaymentMethod method = BidPaymentMethod.stripe,
  DateTime? replyDueAt,
  DateTime? orderBefore,
  List<BidNegotiationMessage> messages = const [requestProposal],
  List<ShoppingItem>? items,
}) => BidNegotiation(
  bidId: 'bid1',
  announcementId: 'ann1',
  status: status,
  role: role,
  round: 1,
  myTurn: myTurn,
  canCounter: canCounter,
  proposedGrossEur: gross,
  commissionEur: fee,
  netEur: net,
  weightKg: 1.5,
  contentCategory: 'Robe en lin',
  counterpartyName: traveler,
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  departureDate: DateTime(2027, 1, 5),
  messages: messages,
  parcelKind: shopping ? 'SHOPPING' : 'STANDARD',
  shoppingMerchantName: shopping ? 'Zara' : null,
  shoppingExpectedDeliveryDate: shopping ? DateTime(2026, 12, 29) : null,
  shoppingParcelValue: shopping ? 75.9 : null,
  shoppingParcelValueCurrency: shopping ? 'EUR' : null,
  shoppingItems: items ?? [if (shopping) shoppingTestItem()],
  roundsLimited: false,
  paymentMethod: method,
  shoppingReplyDueAt: replyDueAt,
  shoppingOrderBefore: orderBefore,
);
