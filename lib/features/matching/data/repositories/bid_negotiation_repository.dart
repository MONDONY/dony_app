import 'package:dony/features/matching/data/datasources/bid_negotiation_remote_datasource.dart';
import 'package:dony/features/matching/data/models/bid_checkout_response_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';

/// Pass-through vers [BidNegotiationRemoteDatasource].
///
/// Aucun try/catch ici : les erreurs remontent telles quelles jusqu'au BLoC,
/// seul endroit où elles sont traduites (`unwrapDioError`).
class BidNegotiationRepository {
  final BidNegotiationRemoteDatasource _datasource;

  BidNegotiationRepository(this._datasource);

  Future<BidNegotiation> propose({
    required String announcementId,
    required double? weightKg,
    required String description,
    required String contentCategory,
    String? recipientName,
    String? recipientPhone,
    String? recipientUsername,
    required double proposedTotalEur,
    BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
    String? countryCode,
    List<String>? photoKeys,
    List<Map<String, dynamic>>? customItems,
    List<Map<String, dynamic>>? gridItems,
    required double parcelValue,
    required bool customsRiskAcknowledged,
    ShoppingDetails? shopping,
    String? message,
  }) => _datasource.propose(
    announcementId: announcementId,
    weightKg: weightKg,
    description: description,
    contentCategory: contentCategory,
    recipientName: recipientName,
    recipientPhone: recipientPhone,
    recipientUsername: recipientUsername,
    proposedTotalEur: proposedTotalEur,
    paymentMethod: paymentMethod,
    countryCode: countryCode,
    photoKeys: photoKeys,
    customItems: customItems,
    gridItems: gridItems,
    parcelValue: parcelValue,
    customsRiskAcknowledged: customsRiskAcknowledged,
    shopping: shopping,
    message: message,
  );

  Future<BidNegotiation> counter(
    String bidId, {
    double? proposedTotalEur,
    double? proposedNetEur,
    String? body,
  }) => _datasource.counter(
    bidId,
    proposedTotalEur: proposedTotalEur,
    proposedNetEur: proposedNetEur,
    body: body,
  );

  Future<BidNegotiation> accept(String bidId) => _datasource.accept(bidId);

  Future<BidNegotiation> reject(String bidId) => _datasource.reject(bidId);

  Future<BidNegotiation> cancel(String bidId) => _datasource.cancel(bidId);

  Future<BidNegotiation> thread(String bidId) => _datasource.thread(bidId);

  Future<void> markRead(String bidId) => _datasource.markRead(bidId);

  Future<BidCheckoutResponseModel> negotiationCheckout(String bidId) =>
      _datasource.negotiationCheckout(bidId);

  Future<List<BidNegotiationSummary>> myNegotiations({bool archived = false}) =>
      _datasource.myNegotiations(archived: archived);

  Future<void> archive(String bidId) => _datasource.archive(bidId);

  Future<void> unarchive(String bidId) => _datasource.unarchive(bidId);

  Future<void> delete(String bidId) => _datasource.delete(bidId);
}
