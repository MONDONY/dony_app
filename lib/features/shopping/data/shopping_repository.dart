import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/models/shopping_trips_page.dart';
import 'package:dony/features/shopping/data/shopping_merchants_repository.dart';
import 'package:dony/features/shopping/data/shopping_remote_datasource.dart';
import 'package:dony/features/shopping/domain/shopping_delivery_window.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart'
    show shoppingTransportMethods;
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart'
    show isFeatureDisabledError;
import 'package:dony/features/tracking/data/tracking_repository.dart';

export 'package:dony/features/shopping/data/shopping_remote_datasource.dart'
    show ReceptionConsentInput, ShoppingOrderInput, ShoppingReceptionInput;

/// Dépôt du colis achat en ligne. Mêmes erreurs que `BidRepository` : les
/// `AppException` de l'intercepteur Dio remontent telles quelles, sans
/// traduction ici.
class ShoppingRepository {
  ShoppingRepository(
    this._datasource,
    this._tracking,
    this._bids, {
    AnnouncementRepository? announcements,
    IShoppingMerchantsRepository? merchants,
    ShoppingConfig Function() config = shoppingConfig,
    DateTime Function() clock = DateTime.now,
  }) : _announcements = announcements,
       _merchants = merchants,
       _config = config,
       _clock = clock;

  final ShoppingRemoteDatasource _datasource;
  final TrackingRepository _tracking;
  final BidRepository _bids;

  /// Repli de [shoppingTrips] sur un back antérieur au lot 3 : sans lui, le
  /// 404 remonte tel quel.
  final AnnouncementRepository? _announcements;
  final IShoppingMerchantsRepository? _merchants;
  final ShoppingConfig Function() _config;
  final DateTime Function() _clock;

  /// Trajets compatibles avec une commande des boutiques [merchantCodes]
  /// (`other` pour une saisie libre), page [page].
  ///
  /// Back du lot 3 : `GET /announcements/shopping-trips`, toutes ses erreurs
  /// remontent telles quelles (`feature-disabled`,
  /// `shopping-delivery-too-early`, `shopping-delivery-fixed`…).
  ///
  /// Back antérieur (404 sans `feature-disabled`, route absente) : repli
  /// local. La fenêtre est calculée sur le catalogue
  /// ([shoppingDeliveryWindowFor]), puis la recherche publique en avion à
  /// partir du premier départ accepté, filtrée ici : pays de départ = pays
  /// de livraison de la boutique la plus lente, pays d'arrivée =
  /// [arrivalCountry] (chaque filtre seulement quand les deux valeurs sont
  /// connues), carte ou Mobile Money accepté ([shoppingTransportMethods]),
  /// jamais un départ avant le premier départ accepté ; tri par départ puis
  /// prix au kilo.
  Future<ShoppingTripsPage> shoppingTrips({
    required List<String> merchantCodes,
    DateTime? deliveryDate,
    String? arrivalCountry,
    int page = 0,
  }) async {
    try {
      return await _datasource.getShoppingTrips(
        merchantCodes: merchantCodes,
        deliveryDate: deliveryDate,
        arrivalCountry: arrivalCountry,
        page: page,
      );
    } catch (e) {
      final announcements = _announcements;
      final legacy =
          unwrapDioError(e) is NotFoundException && !isFeatureDisabledError(e);
      if (!legacy || announcements == null) rethrow;
      return _legacyShoppingTrips(
        announcements,
        merchantCodes: merchantCodes,
        deliveryDate: deliveryDate,
        arrivalCountry: arrivalCountry,
        page: page,
      );
    }
  }

  Future<ShoppingTripsPage> _legacyShoppingTrips(
    AnnouncementRepository announcements, {
    required List<String> merchantCodes,
    required DateTime? deliveryDate,
    required String? arrivalCountry,
    required int page,
  }) async {
    final catalog = await _merchants?.merchants() ?? kEmbeddedShoppingMerchants;
    final window = shoppingDeliveryWindowFor(
      shoppingMerchantsForCodes(merchantCodes, catalog),
      today: _clock(),
    );
    final delivery = window.deliveryDateFor(deliveryDate);
    final earliest = shoppingEarliestDeparture(delivery, _config());
    final result = await announcements.searchAnnouncementsPage(
      transportMode: TransportMode.plane,
      departureDateFrom: earliest,
      page: page,
    );
    final arrival = arrivalCountry?.trim().toUpperCase();
    final trips = [
      for (final trip in result.content)
        if (_legacyCompatible(
          trip,
          earliest: earliest,
          departureCountry: window.deliveryCountry,
          arrivalCountry: arrival == null || arrival.isEmpty ? null : arrival,
        ))
          trip,
    ]..sort(_byDepartureThenPrice);
    return ShoppingTripsPage(
      deliveryDate: delivery,
      deliveryDateMin: window.min,
      deliveryDateMax: window.max,
      earliestDeparture: earliest,
      slowDelivery: window.slow,
      trips: trips,
      page: page,
      hasMore: (page + 1) * kShoppingTripsPageSize < result.totalElements,
    );
  }

  static bool _legacyCompatible(
    AnnouncementModel trip, {
    required DateTime earliest,
    required String departureCountry,
    required String? arrivalCountry,
  }) {
    if (trip.transportMode != TransportMode.plane) return false;
    final departure = trip.departureDate;
    final day = DateTime(departure.year, departure.month, departure.day);
    if (day.isBefore(earliest)) return false;
    final from = trip.departureCountryCode?.trim().toUpperCase();
    if (from != null && from.isNotEmpty && from != departureCountry) {
      return false;
    }
    final to = trip.arrivalCountryCode?.trim().toUpperCase();
    if (arrivalCountry != null &&
        to != null &&
        to.isNotEmpty &&
        to != arrivalCountry) {
      return false;
    }
    return shoppingTransportMethods(trip).isNotEmpty;
  }

  static int _byDepartureThenPrice(AnnouncementModel a, AnnouncementModel b) {
    final byDate = a.departureDate.compareTo(b.departureDate);
    if (byDate != 0) return byDate;
    return (a.pricePerKg ?? double.infinity).compareTo(
      b.pricePerKg ?? double.infinity,
    );
  }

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
