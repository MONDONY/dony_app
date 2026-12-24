import 'package:dio/dio.dart' show DioException;
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_departure.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/models/shopping_next_trips.dart';
import 'package:dony/features/shopping/data/models/shopping_trips_page.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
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

/// Pages du serveur lues au plus par appel du repli local de
/// [ShoppingRepository.shoppingTrips].
const int kShoppingLegacyMaxServerPages = 5;

DateTime _utcNow() => DateTime.now().toUtc();

/// Réponse d'un back antérieur au lot 3 à `GET
/// /announcements/shopping-trips`, qui déclenche le repli local :
/// - 400 `bad-parameter` (ProblemDetail `type` en `…/bad-parameter` ou
///   `code`, avec `parameter: id` ou sans `parameter`) : sans route littérale, le chemin tombe sur
///   `GET /announcements/{id}` dont l'identifiant UUID ne se lit pas
///   (`MethodArgumentTypeMismatchException` du `GlobalExceptionHandler`) ;
/// - 404 sans `feature-disabled` (route absente).
/// Jamais pour `feature-disabled` (fonction éteinte), un 422 ou une autre
/// erreur.
bool isLegacyShoppingTripsError(Object error) {
  if (isFeatureDisabledError(error)) return false;
  final app = unwrapDioError(error);
  if (app is NotFoundException) return true;
  if (error is! DioException || error.response?.statusCode != 400) {
    return false;
  }
  final data = error.response?.data;
  if (data is! Map) return false;
  final type = data['type'];
  final badParameter =
      (type is String && type.split('/').last == 'bad-parameter') ||
      data['code'] == 'bad-parameter';
  // Le nouveau back peut aussi rendre `bad-parameter` pour `deliveryDate` ou
  // `page` illisibles : seul l'identifiant de `/{id}` signe l'ancien back.
  final parameter = data['parameter'];
  return badParameter && (parameter == null || parameter == 'id');
}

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
    DateTime Function() clock = _utcNow,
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
  /// Back antérieur ([isLegacyShoppingTripsError] : 400 `bad-parameter` de
  /// la route `/{id}`, ou 404 sans `feature-disabled`) : repli local. La fenêtre est calculée sur le catalogue
  /// ([shoppingDeliveryWindowFor]), puis la recherche publique en avion à
  /// partir du premier départ accepté, filtrée ici : pays de départ = pays
  /// de livraison de la boutique la plus lente, pays d'arrivée =
  /// [arrivalCountry] (chaque filtre seulement quand les deux valeurs sont
  /// connues), un moyen de paiement proposable ([shoppingTransportMethods]),
  /// jamais un départ avant le premier départ accepté ; tri par départ puis
  /// prix au kilo.
  ///
  /// Les trajets payables en espèces seulement ne sont demandés
  /// (`includeCash: true`) que si le back autorise les espèces à la livraison
  /// ([ShoppingConfig.cashAllowed]) ; sans cela, la liste est celle du lot 3.
  /// Le repli local suit la même règle.
  Future<ShoppingTripsPage> shoppingTrips({
    required List<String> merchantCodes,
    DateTime? deliveryDate,
    String? arrivalCountry,
    String? arrivalCity,
    int page = 0,
  }) async {
    try {
      return await _datasource.getShoppingTrips(
        merchantCodes: merchantCodes,
        deliveryDate: deliveryDate,
        arrivalCountry: arrivalCountry,
        arrivalCity: arrivalCity,
        page: page,
        includeCash: _config().cashAllowed,
      );
    } catch (e) {
      final announcements = _announcements;
      if (!isLegacyShoppingTripsError(e) || announcements == null) rethrow;
      return _legacyShoppingTrips(
        announcements,
        merchantCodes: merchantCodes,
        deliveryDate: deliveryDate,
        arrivalCountry: arrivalCountry,
        page: page,
      );
    }
  }

  /// Trajet [tripId] relu pour une commande des boutiques [merchantCodes], ou
  /// nul s'il ne convient plus (complet, parti, trop proche, demande déjà en
  /// cours) : mêmes règles que [shoppingTrips], une seule recherche au back.
  /// La date rendue est celle à envoyer avec la proposition.
  ///
  /// [maxKg] : poids maximum que ce voyageur accepte par commande, nul sans
  /// maximum.
  Future<({AnnouncementModel trip, DateTime deliveryDate, double? maxKg})?>
  recheckTrip(
    String tripId, {
    required List<String> merchantCodes,
    String? arrivalCountry,
    String? arrivalCity,
  }) async {
    final page = await _datasource.getShoppingTrips(
      merchantCodes: merchantCodes,
      arrivalCountry: arrivalCountry,
      arrivalCity: arrivalCity,
      tripId: tripId,
      includeCash: _config().cashAllowed,
    );
    for (final trip in page.trips) {
      if (trip.id == tripId) {
        return (
          trip: trip,
          deliveryDate: page.deliveryDate,
          maxKg: page.maxKgByTrip[tripId],
        );
      }
    }
    return null;
  }

  /// Prochains départs vers [arrivalCity], les [size] premiers, avec le
  /// dernier jour pour commander dans chaque boutique. Aucun repli ici : un
  /// back sans cette route laisse l'accueil Shopping d'avant.
  Future<ShoppingDeparturesPage> shoppingDepartures({
    required String arrivalCity,
    String? arrivalCountry,
    int size = kShoppingDeparturesPageSize,
  }) => _datasource.getShoppingDepartures(
    arrivalCity: arrivalCity,
    arrivalCountry: arrivalCountry,
    size: size,
    includeCash: _config().cashAllowed,
  );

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
      // Jour civil UTC, comme le back (plancher, fin, tolérance d'un jour).
      today: _clock().toUtc(),
    );
    final delivery = window.deliveryDateFor(deliveryDate);
    final config = _config();
    final cashAllowed = config.cashAllowed;
    final earliest = shoppingEarliestDeparture(delivery, config);
    final arrival = arrivalCountry?.trim().toUpperCase();
    // Pages du serveur lues jusqu'à une page pleine de trajets compatibles,
    // la fin des résultats ou [kShoppingLegacyMaxServerPages] : jamais une
    // page vide annoncée « suite » tant qu'il reste de quoi lire. [page] de
    // la réponse = dernière page du serveur lue ; l'appelant demande la
    // suivante (`page + 1`).
    final trips = <AnnouncementModel>[];
    var serverPage = page;
    var serverHasMore = false;
    for (var read = 0; read < kShoppingLegacyMaxServerPages; read++) {
      final result = await announcements.searchAnnouncementsPage(
        transportMode: TransportMode.plane,
        departureDateFrom: earliest,
        sortBy: 'date',
        page: serverPage,
      );
      trips.addAll(
        result.content.where(
          (trip) => _legacyCompatible(
            trip,
            earliest: earliest,
            departureCountry: window.deliveryCountry,
            arrivalCountry: arrival == null || arrival.isEmpty ? null : arrival,
            cashAllowed: cashAllowed,
          ),
        ),
      );
      serverHasMore =
          result.content.isNotEmpty &&
          (serverPage + 1) * kShoppingTripsPageSize < result.totalElements;
      if (!serverHasMore ||
          trips.length >= kShoppingTripsPageSize ||
          read == kShoppingLegacyMaxServerPages - 1) {
        break;
      }
      serverPage++;
    }
    trips.sort(_byDepartureThenPrice);
    return ShoppingTripsPage(
      deliveryDate: delivery,
      deliveryDateMin: window.min,
      deliveryDateMax: window.max,
      earliestDeparture: earliest,
      slowDelivery: window.slow,
      trips: trips,
      page: serverPage,
      hasMore: serverHasMore,
    );
  }

  static bool _legacyCompatible(
    AnnouncementModel trip, {
    required DateTime earliest,
    required String departureCountry,
    required String? arrivalCountry,
    required bool cashAllowed,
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
    return shoppingTransportMethods(trip, cashAllowed: cashAllowed).isNotEmpty;
  }

  static int _byDepartureThenPrice(AnnouncementModel a, AnnouncementModel b) {
    final byDate = a.departureDate.compareTo(b.departureDate);
    if (byDate != 0) return byDate;
    return (a.pricePerKg ?? double.infinity).compareTo(
      b.pricePerKg ?? double.infinity,
    );
  }

  /// Accord de réception du voyageur : adresse, nom sur le colis, accord.
  /// « Je reçois des achats en ligne » d'un trajet du voyageur connecté.
  Future<TripShoppingOption> tripOption(String tripId) =>
      _datasource.getTripOption(tripId);

  Future<TripShoppingOption> saveTripOption(
    String tripId,
    TripShoppingOption option,
  ) => _datasource.saveTripOption(tripId, option);

  /// Dernier réglage, repris à la publication du trajet suivant ; nul s'il n'y
  /// en a jamais eu.
  Future<TripShoppingOption?> lastTripOption() =>
      _datasource.getLastTripOption();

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

  /// Colis resté à quai (lot 5) : attendre le prochain voyage, lire les trajets
  /// possibles, l'emporter.
  Future<BidModel> waitForNextTrip(String bidId) =>
      _datasource.waitForNextTrip(bidId);

  Future<ShoppingNextTrips> nextTrips(String bidId) =>
      _datasource.nextTrips(bidId);

  Future<BidModel> moveToNextTrip(String bidId, String announcementId) =>
      _datasource.moveToNextTrip(bidId, announcementId);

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

  /// Image d'un article de la sélection, pour la proposition d'une commande
  /// (lot 3) : même chemin que le préremplissage du lot 2b (`POST
  /// /bids/photos`, clé `bids/{senderId}/…`).
  Future<String> uploadItemImage(String filePath) =>
      _bids.uploadBidPhoto(filePath);
}
