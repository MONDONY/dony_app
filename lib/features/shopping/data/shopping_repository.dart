import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/shopping_remote_datasource.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';

export 'package:dony/features/shopping/data/shopping_remote_datasource.dart'
    show ReceptionConsentInput, ShoppingOrderInput, ShoppingReceptionInput;

/// Dépôt du colis achat en ligne. Mêmes erreurs que `BidRepository` : les
/// `AppException` de l'intercepteur Dio remontent telles quelles, sans
/// traduction ici.
class ShoppingRepository {
  ShoppingRepository(this._datasource, this._tracking, this._bids);

  final ShoppingRemoteDatasource _datasource;
  final TrackingRepository _tracking;
  final BidRepository _bids;

  /// Accord de réception du voyageur : adresse, nom sur le colis, accord.
  Future<void> recordConsent(String bidId, ReceptionConsentInput input) =>
      _datasource.recordConsent(bidId, input);

  Future<BidModel> addOrder(String bidId, ShoppingOrderInput input) =>
      _datasource.addOrder(bidId, input);

  Future<BidModel> updateOrder(
    String bidId,
    String orderId,
    ShoppingOrderInput input,
  ) => _datasource.updateOrder(bidId, orderId, input);

  Future<BidModel> deleteOrder(String bidId, String orderId) =>
      _datasource.deleteOrder(bidId, orderId);

  Future<BidModel> confirmReception(
    String bidId,
    ShoppingReceptionInput input,
  ) => _datasource.confirmReception(bidId, input);

  /// Carton arrivé chez le voyageur après l'annulation ou le refus du colis.
  Future<BidModel> declareStray(
    String bidId,
    List<String> photoKeys,
    String? comment,
  ) => _datasource.declareStray(bidId, photoKeys, comment);

  /// Photo de réception : clé `tracking/{bidId}/…`, la seule que le back
  /// accepte pour la réception.
  Future<String> uploadReceptionPhoto(String bidId, String filePath) =>
      _tracking.uploadTrackingPhoto(bidId, filePath);

  /// Capture d'une commande : clé `bids/{senderId}/…`, la seule que le back
  /// accepte pour une capture de commande.
  Future<String> uploadOrderCapture(String filePath) =>
      _bids.uploadBidPhoto(filePath);
}
