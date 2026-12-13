import 'package:dony/features/matching/data/datasources/bid_remote_datasource.dart';
import 'package:dony/features/matching/data/models/acceptance_response.dart';
import 'package:dony/features/matching/data/models/bid_checkout_response_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_quote_response.dart';
import 'package:dony/features/matching/data/models/commission_allocation_preview.dart';
import 'package:dony/features/matching/data/models/contact_phone_model.dart';
import 'package:dony/features/matching/data/models/traveler_bids_page.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';

class BidRepository {
  final BidRemoteDatasource _datasource;

  BidRepository(this._datasource);

  Future<String> uploadBidPhoto(String filePath) =>
      _datasource.uploadBidPhoto(filePath);

  Future<BidCheckoutResponseModel> checkoutBid({
    required String announcementId,
    required double weightKg,
    required String description,
    required String contentCategory,
    String? recipientName,
    String? recipientPhone,
    String? recipientUsername,
    List<String>? photoKeys,
    List<Map<String, dynamic>>? gridItems,
    required double parcelValue,
    required bool customsRiskAcknowledged,
    ShoppingDetails? shopping,
  }) => _datasource.checkoutBid(
    announcementId: announcementId,
    weightKg: weightKg,
    description: description,
    contentCategory: contentCategory,
    recipientName: recipientName,
    recipientPhone: recipientPhone,
    recipientUsername: recipientUsername,
    photoKeys: photoKeys,
    gridItems: gridItems,
    parcelValue: parcelValue,
    customsRiskAcknowledged: customsRiskAcknowledged,
    shopping: shopping,
  );

  Future<BidQuoteResponse> quoteBid({
    required String announcementId,
    double? weightKg,
    String? promoCode,
    List<Map<String, dynamic>>? gridItems,
  }) => _datasource.quoteBid(
    announcementId: announcementId,
    weightKg: weightKg,
    promoCode: promoCode,
    gridItems: gridItems,
  );

  Future<BidModel> createBid({
    required String announcementId,
    required double weightKg,
    required String description,
    required String contentCategory,
    String? recipientName,
    String? recipientPhone,
    String? recipientUsername,
    BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
    String? countryCode,
    String? promoCode,
    List<String>? photoKeys,
    List<Map<String, dynamic>>? gridItems,
    required double parcelValue,
    required bool customsRiskAcknowledged,
    ShoppingDetails? shopping,
  }) => _datasource.createBid(
    announcementId: announcementId,
    weightKg: weightKg,
    description: description,
    contentCategory: contentCategory,
    recipientName: recipientName,
    recipientPhone: recipientPhone,
    recipientUsername: recipientUsername,
    paymentMethod: paymentMethod,
    countryCode: countryCode,
    promoCode: promoCode,
    photoKeys: photoKeys,
    gridItems: gridItems,
    parcelValue: parcelValue,
    customsRiskAcknowledged: customsRiskAcknowledged,
    shopping: shopping,
  );

  Future<List<BidModel>> getBidsForAnnouncement(String announcementId) =>
      _datasource.getBidsForAnnouncement(announcementId);

  Future<BidModel> getBidById(String bidId) => _datasource.getBidById(bidId);

  Future<List<BidModel>> getMyBids() => _datasource.getMyBids();

  /// Mes colis dans [statuses] seulement (voir
  /// [BidRemoteDatasource.getMyBidsFiltered]).
  Future<List<BidModel>> getMyBidsFiltered({
    required Set<String> statuses,
    String? announcementId,
    int maxPages = 10,
    bool includeNegotiating = false,
  }) => _datasource.getMyBidsFiltered(
    statuses: statuses,
    announcementId: announcementId,
    maxPages: maxPages,
    includeNegotiating: includeNegotiating,
  );

  /// Numéro de la contrepartie, récupéré au moment de l'appel téléphonique.
  Future<String?> getCounterpartyPhone(String bidId) =>
      _datasource.getCounterpartyPhone(bidId);

  /// Numéro de la contrepartie et son niveau de vérification.
  Future<ContactPhoneModel> getCounterpartyContact(String bidId) =>
      _datasource.getCounterpartyContact(bidId);

  Future<TravelerBidsPage> getTravelerBids({int page = 0, int size = 20}) =>
      _datasource.getTravelerBids(page: page, size: size);

  Future<BidModel> acceptBid(String bidId) => _datasource.acceptBid(bidId);

  Future<BidModel> acceptMobileMoneyBid(String bidId) =>
      _datasource.acceptMobileMoneyBid(bidId);

  Future<BidModel> rejectBid(String bidId, {String? reason}) =>
      _datasource.rejectBid(bidId, reason: reason);

  Future<BidModel> cancelBid(String bidId, {String? reason}) =>
      _datasource.cancelBid(bidId, reason: reason);

  Future<String> uploadRefusalPhoto(String bidId, String filePath) =>
      _datasource.uploadRefusalPhoto(bidId, filePath);

  Future<BidModel> refuseParcel(
    String bidId, {
    required String reason,
    String? photoKey,
  }) => _datasource.refuseParcel(bidId, reason: reason, photoKey: photoKey);

  Future<BidModel> changeRecipient(
    String bidId, {
    String? recipientName,
    String? recipientPhone,
    String? recipientUsername,
  }) => _datasource.changeRecipient(
    bidId,
    recipientName: recipientName,
    recipientPhone: recipientPhone,
    recipientUsername: recipientUsername,
  );

  Future<BidModel> requestRecipientReplacement(String bidId) =>
      _datasource.requestRecipientReplacement(bidId);

  Future<void> hideBid(String bidId) => _datasource.hideBid(bidId);

  Future<bool> cancelBeforePayment(String bidId) =>
      _datasource.cancelBeforePayment(bidId);

  Future<void> dismissBidAsTraveler(String bidId) =>
      _datasource.dismissBidAsTraveler(bidId);

  Future<BidModel> confirmPresence(String bidId) =>
      _datasource.confirmPresence(bidId);

  Future<BidModel> confirmPayment(String bidId) =>
      _datasource.confirmPayment(bidId);

  Future<CommissionAllocationPreview> previewCommissionAllocation(
    String bidId, {
    String? fundingCurrency,
  }) => _datasource.previewCommissionAllocation(
    bidId,
    fundingCurrency: fundingCurrency,
  );

  Future<AcceptanceResponse> acceptBidWithCommission(
    String bidId, {
    String commissionSource = 'WALLET_FIRST',
    String? fundingCurrency,
  }) => _datasource.acceptBidWithCommission(
    bidId,
    commissionSource: commissionSource,
    fundingCurrency: fundingCurrency,
  );

  Future<ConfirmResponse> confirmCommissionAcceptance(String bidId) =>
      _datasource.confirmCommissionAcceptance(bidId);
}
