import 'package:dony/core/urgency/dony_urgency.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/mobile_money_network.dart';
import 'package:dony/features/matching/data/models/series_date_model.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/matching/data/models/trip_carrier.dart';
import 'package:dony/features/matching/data/models/trip_parcels_summary.dart';
import 'package:dony/features/matching/data/models/trip_stops.dart';
import 'package:dony/features/traveler_status/data/traveler_status.dart';
import 'package:json_annotation/json_annotation.dart';

part 'announcement_model.g.dart';

/// Représente un article d'une grille de prix (mode MIXED).
/// Ne fait pas partie du modèle généré — pas de @JsonSerializable car la
/// classe est simple et n'est pas un `part` du fichier d'annotation.
class AnnouncementGridItemModel {
  final String id;
  final String label;

  /// Net voyageur de cet article de grille. `null` pour une session
  /// anonyme : masqué exactement comme `AnnouncementModel.pricePerKg`
  /// (`GuestSession.travelerNetOrNull` appelé depuis `PriceGridService`
  /// côté backend). `unitPriceDisplay` reste toujours servi.
  final double? unitPriceNet;
  final double unitPriceDisplay;

  /// Équivalent ESTIMÉ de [unitPriceDisplay] dans la devise active du lecteur,
  /// calculé par le serveur au taux courant. `null` quand le lecteur lit déjà
  /// dans la devise de l'annonce (ou backend antérieur au lot 5).
  final double? convertedUnitPriceDisplay;

  const AnnouncementGridItemModel({
    required this.id,
    required this.label,
    this.unitPriceNet,
    required this.unitPriceDisplay,
    this.convertedUnitPriceDisplay,
  });

  factory AnnouncementGridItemModel.fromJson(Map<String, dynamic> json) =>
      AnnouncementGridItemModel(
        id: json['id'] as String,
        label: json['label'] as String,
        unitPriceNet: (json['unitPriceNet'] as num?)?.toDouble(),
        unitPriceDisplay: (json['unitPriceDisplay'] as num).toDouble(),
        convertedUnitPriceDisplay: (json['convertedUnitPriceDisplay'] as num?)
            ?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'unitPriceNet': unitPriceNet,
    'unitPriceDisplay': unitPriceDisplay,
    'convertedUnitPriceDisplay': convertedUnitPriceDisplay,
  };
}

@JsonSerializable()
class TravelerProfile {
  final String id;
  final String? displayName;
  final String? phoneNumber;
  final double? averageRating;
  final int? totalTrips;
  final bool gpPro;
  final bool isProAccount;
  final bool kycVerified;

  /// URL de l'avatar du voyageur (nullable, fourni par le backend).
  final String? avatarUrl;

  /// Ce voyageur accepte les demandes d'expéditeurs non vérifiés (il a désactivé
  /// « profils vérifiés uniquement »). Par défaut false, ce qui correspond au
  /// réglage par défaut des comptes et au cas d'un backend plus ancien.
  final bool acceptsUnverified;

  /// Statut légal déclaré par le voyageur (lot 2). `null` : pas encore
  /// déclaré, ou back antérieur au statut : aucune pastille.
  @JsonKey(fromJson: TravelerStatus.parse, toJson: travelerStatusToJson)
  final TravelerStatus? travelerStatus;

  /// Raison sociale, numéro et pays d'immatriculation d'un professionnel
  /// (déclarés, non vérifiés par Yadony). Toujours `null` pour un particulier.
  final String? businessName;
  final String? businessRegistrationNumber;
  final String? businessCountry;

  const TravelerProfile({
    required this.id,
    this.displayName,
    this.phoneNumber,
    this.averageRating,
    this.totalTrips,
    this.gpPro = false,
    this.isProAccount = false,
    this.kycVerified = false,
    this.avatarUrl,
    this.acceptsUnverified = false,
    this.travelerStatus,
    this.businessName,
    this.businessRegistrationNumber,
    this.businessCountry,
  });

  factory TravelerProfile.fromJson(Map<String, dynamic> json) =>
      _$TravelerProfileFromJson(json);

  Map<String, dynamic> toJson() => _$TravelerProfileToJson(this);

  /// Initiales, dérivées du seul nom affiché.
  String get resolvedInitials {
    if (displayName != null && displayName!.isNotEmpty) {
      final parts = displayName!.trim().split(' ');
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return displayName![0].toUpperCase();
    }
    return '?';
  }
}

int _likeCountFromJson(Object? v) => (v as num?)?.toInt() ?? 0;

@JsonSerializable()
class AnnouncementModel {
  final String id;
  final String travelerId;
  final String departureCity;
  final String arrivalCity;

  /// Code pays ISO-2 (ex: "US") du départ / arrivée. Fourni par le backend.
  final String? departureCountryCode;
  final String? arrivalCountryCode;

  /// Drapeau emoji (ex: "🇺🇸") résolu par le backend depuis le code pays.
  final String? departureFlag;
  final String? arrivalFlag;
  final DateTime departureDate;
  // "HH:mm" format, null if not set
  final String? departureTime;
  final String? arrivalTime;
  // Date d'arrivée si différente du départ (vol de nuit) ; null = même jour.
  final DateTime? arrivalDate;
  final AddressData? pickupAddress;
  final AddressData? deliveryAddress;
  final double availableKg;
  final double totalKg;

  /// Net voyageur. `null` pour une session anonyme : le backend masque le
  /// net aux invités (il révélerait le taux de commission, parfois négocié
  /// par voyageur). Utiliser [pricePerKgDisplay] pour l'affichage côté
  /// expéditeur, qui reste fourni.
  final double? pricePerKg;

  /// Prix au kilo affiché à l'EXPÉDITEUR = `pricePerKg` (net voyageur) + commission Yadony.
  /// Fourni par le backend (symétrique de `unitPriceDisplay` du mode MIXED) ; null si
  /// absent (anciens payloads / mode MIXED). Utiliser l'extension `senderPricePerKg`
  /// qui retombe sur un calcul net×multiplicateur le cas échéant.
  final double? pricePerKgDisplay;
  @JsonKey(fromJson: transportModeFromWire, toJson: _transportModeToWireOrNull)
  final TransportMode? transportMode;

  /// Escales d'un trajet en avion (FLUTTER-GE). `null` = non renseigné, ou
  /// back antérieur : rien n'est affiché.
  @JsonKey(
    name: 'stopsCount',
    fromJson: tripStopsFromWire,
    toJson: tripStopsToWire,
  )
  final TripStops? stops;
  final String status;
  final int? bidsCount;

  /// Personnes qui ont vu ce trajet. Servi par la recherche au seul voyageur
  /// propriétaire ; nul pour tout autre lecteur et sur un back plus ancien.
  final int? uniqueViewerCount;

  /// Nombre de demandes (bids) en attente d'acceptation pour ce trajet.
  /// Exposé par `GET /announcements/my`. `0` si absent (ex: endpoint search).
  @JsonKey(defaultValue: 0)
  final int pendingBidCount;

  /// Nombre de demandes (bids) acceptées / colis confirmés pour ce trajet.
  /// Exposé par `GET /announcements/my`. `0` si absent.
  @JsonKey(defaultValue: 0)
  final int confirmedParcelCount;

  /// Colis hors Yadony enregistrés par le voyageur sur ce trajet. Servi à
  /// l'équipe du trajet seulement, et quand la fonction est allumée : absent
  /// (`null`, sans valeur par défaut) = fonction éteinte ou lecteur hors
  /// équipe, rien de « hors Yadony » ne s'affiche. `0` = allumée, aucun colis.
  final int? externalParcelCount;

  /// Kilos de ces colis hors Yadony. Déjà retirés de [availableKg] côté back
  /// (réservés) : ne jamais les retirer une seconde fois. Même règle
  /// d'absence que [externalParcelCount].
  final double? externalParcelKg;
  final TravelerProfile? traveler;
  final String? description;

  /// Instructions d'arrivée laissées par le voyageur pour l'expéditeur (ex :
  /// point de rendez-vous précis, consignes de retrait). Facultatif.
  final String? arrivalInstructions;

  /// Reports encore possibles (vol annulé, voyage repoussé), sur 2. Nul pour
  /// un back antérieur au compteur : inconnu, la tuile reste ouverte.
  final int? remainingReschedules;
  final List<String>? acceptedContentTypes;
  final List<String>? refusedTypes;
  final DateTime createdAt;
  final DateTime updatedAt;
  @JsonKey(fromJson: acceptedPaymentMethodsFromJson)
  final Set<BidPaymentMethod> acceptedPaymentMethods;

  /// Réseaux mobile money des comptes actifs du voyageur, dans la devise du
  /// trajet (un par compte, sans numéro). Vide quand le mobile money n'est
  /// pas disponible, et sur un back antérieur qui ne sert pas la clé.
  @JsonKey(
    fromJson: mobileMoneyNetworksFromJson,
    toJson: mobileMoneyNetworksToJson,
  )
  final List<MobileMoneyNetwork> acceptedMobileMoneyNetworks;
  final String? capacityUnit;
  final String pricingMode;

  /// Articles disponibles dans la grille de prix (mode MIXED uniquement).
  /// Vide pour le mode KG.
  @JsonKey(fromJson: _gridItemsFromJson, toJson: _gridItemsToJson)
  final List<AnnouncementGridItemModel> priceGridItems;

  /// Capacité réservée à la négociation (trajet dédié). `0` pour un trajet
  /// public classique. `> 0` ⇒ trajet dédié (cf. [isDedicated]).
  final double reservedKg;

  /// Le surplus a déjà été ouvert au public (action définitive, non répétable).
  final bool surplusPublished;

  /// Date limite de dépôt : jusqu'à quand les expéditeurs peuvent remettre
  /// leurs colis au voyageur. Définie à la création ; null pour les anciennes
  /// annonces.
  final DateTime? handoverDeadline;

  /// Indique si ce trajet est dans les favoris de l'utilisateur courant.
  /// Fourni par le backend sur les endpoints de feed ; `false` par défaut.
  @JsonKey(defaultValue: false)
  final bool isFavorite;

  /// Nombre de « j'aime » publics du trajet. Absent d'un ancien back : 0.
  @JsonKey(fromJson: _likeCountFromJson)
  final int likeCount;

  /// L'utilisateur courant a aimé ce trajet. Absent d'un ancien back : false.
  @JsonKey(defaultValue: false)
  final bool likedByMe;

  /// Urgence calculée côté backend (`dony.urgency.threshold-days`). Source de
  /// vérité quand présente ; `null` pour les anciens payloads (repli local
  /// via [isUrgent]).
  final bool? urgent;

  /// Devise du trajet, figée à la création. `EUR` par défaut pour les
  /// anciens payloads sans ce champ.
  @JsonKey(defaultValue: 'EUR')
  final String currency;

  /// Le voyageur accepte les propositions de prix de l'expéditeur.
  /// `false` par défaut pour les anciens payloads : un trajet publié avant
  /// cette fonctionnalité reste à prix ferme.
  @JsonKey(defaultValue: false)
  final bool negotiable;

  /// Équivalent de [pricePerKg] converti par le SERVEUR dans la devise du
  /// lecteur courant (`ExchangeRateService.convert`). `null` quand le
  /// backend n'a rien à convertir (lecteur anonyme, devise déjà identique,
  /// ancien payload). Jamais recalculé côté client : le taux vit en base.
  final double? convertedPricePerKg;

  /// Devise cible de [convertedPricePerKg], celle du lecteur. `null` en
  /// même temps que [convertedPricePerKg].
  final String? convertedCurrency;

  /// Prix au kilo **affiché à l'expéditeur** ([pricePerKgDisplay], le BRUT),
  /// converti par le SERVEUR dans la devise du lecteur courant. Ajouté (PR
  /// #219) pour compenser le masquage de [pricePerKg] (le net) aux lecteurs
  /// anonymes : sans lui, un invité perdait toute conversion de devise sur le
  /// prix au kilo. Servi à tous les lecteurs, jamais retiré à un inscrit.
  /// `null` quand le backend n'a rien à convertir (devise déjà identique,
  /// ancien payload, ou trajet sans tarif au kilo exploitable).
  final double? pricePerKgDisplayConverted;

  /// Voyage à plusieurs étapes (FLUTTER-4D) : identifiant commun aux étapes
  /// d'un même voyage. `null` pour un trajet isolé ou un backend antérieur.
  final String? tripGroupId;

  /// Rang de cette étape dans son voyage, à partir de 1. `null` hors voyage.
  final int? tripLegIndex;

  /// Nombre d'étapes encore présentes dans le voyage. `null` hors voyage.
  final int? tripLegCount;

  /// Trajet récurrent par dates précises (yadony-back #525) : série commune
  /// au trajet d'origine et à ses copies. `null` hors série ou back antérieur.
  final String? seriesId;

  /// La devise peut encore changer en modification : trajet sans aucune
  /// demande ni offre (FLUTTER-KV, yadony-back #515). Servi au seul
  /// propriétaire par `GET /announcements/{id}` ; `null` pour tout autre
  /// lecteur ou sur un back antérieur, la devise reste alors figée.
  final bool? currencyEditable;

  /// Fuseau IANA de la ville de départ (ex. `Europe/Paris`, yadony-back
  /// #627, PROD-1R). Sert à afficher [handoverDeadline] (instant UTC) à
  /// l'heure de la ville, comme le départ. `null` sur un back antérieur :
  /// l'app retombe alors sur l'heure de l'appareil.
  final String? departureTimezone;

  /// La fenêtre de suivi du trajet est ouverte : l'app peut envoyer la
  /// position du voyageur à la reprise. Servi par « Mes trajets » et, au seul
  /// voyageur propriétaire, par le détail du trajet ; `false` pour tout autre
  /// lecteur ou sur un back antérieur.
  @JsonKey(defaultValue: false)
  final bool trackingActive;

  /// Trajet caché par son voyageur (`POST /announcements/{id}/hide`) : absent
  /// de la recherche, mais statut et colis intacts. Défaut `false` : un back
  /// sans la fonction n'envoie pas le champ.
  @JsonKey(defaultValue: false)
  final bool hidden;

  /// Colis portés (nombre, kilos, net estimé). Servi au seul voyageur par le
  /// détail du trajet ; `null` sans colis ou sur un back antérieur.
  @JsonKey(
    fromJson: TripParcelsSummary.fromJsonOrNull,
    toJson: _parcelsSummaryToJson,
  )
  final TripParcelsSummary? parcelsSummary;

  /// Autres dates de la série de trajets récurrents que cette carte représente
  /// dans la recherche, par date croissante (hors cette annonce). Vide pour un
  /// trajet seul ou sur un back antérieur.
  @JsonKey(fromJson: seriesDatesFromJson, toJson: seriesDatesToJson)
  final List<SeriesDateModel> otherDates;

  /// Trajet de société : magasin de départ (nom, adresse, horaires, ouvert ou
  /// fermé), jamais de téléphone. `null` sans magasin, fonction éteinte ou
  /// back antérieur : le trajet se lit alors comme avant.
  @JsonKey(fromJson: storeFromJson, toJson: storeToJson)
  final StoreModel? departureStore;

  /// Trajet de société : magasin d'arrivée, mêmes règles.
  @JsonKey(fromJson: storeFromJson, toJson: storeToJson)
  final StoreModel? arrivalStore;

  /// Trajet de société : son « Voyageur du trajet », une fois choisi.
  @JsonKey(fromJson: _carrierFromJson, toJson: _carrierToJson)
  final TripCarrierModel? carrier;

  /// Trajet de société, écrans du voyageur allumés côté serveur (drapeau
  /// `carrier-ui`) : `ASSIGNED` (voyageur choisi), `PENDING` (à choisir) ou
  /// `COMPANY_FALLBACK` (la société transporte elle-même). `null` pour un
  /// trajet ordinaire ou un back antérieur.
  final String? carrierState;

  const AnnouncementModel({
    required this.id,
    required this.travelerId,
    required this.departureCity,
    required this.arrivalCity,
    this.departureCountryCode,
    this.arrivalCountryCode,
    this.departureFlag,
    this.arrivalFlag,
    required this.departureDate,
    this.departureTime,
    this.arrivalTime,
    this.arrivalDate,
    this.pickupAddress,
    this.deliveryAddress,
    required this.availableKg,
    required this.totalKg,
    this.pricePerKg,
    this.pricePerKgDisplay,
    this.transportMode,
    this.stops,
    required this.status,
    this.bidsCount,
    this.uniqueViewerCount,
    this.pendingBidCount = 0,
    this.confirmedParcelCount = 0,
    this.externalParcelCount,
    this.externalParcelKg,
    this.traveler,
    this.description,
    this.arrivalInstructions,
    this.remainingReschedules,
    this.acceptedContentTypes,
    this.refusedTypes,
    required this.createdAt,
    required this.updatedAt,
    this.acceptedPaymentMethods = const {BidPaymentMethod.stripe},
    this.acceptedMobileMoneyNetworks = const [],
    this.capacityUnit,
    this.pricingMode = 'KG',
    this.priceGridItems = const [],
    this.reservedKg = 0,
    this.surplusPublished = false,
    this.handoverDeadline,
    this.isFavorite = false,
    this.likeCount = 0,
    this.likedByMe = false,
    this.urgent,
    this.currency = 'EUR',
    this.negotiable = false,
    this.convertedPricePerKg,
    this.convertedCurrency,
    this.pricePerKgDisplayConverted,
    this.tripGroupId,
    this.tripLegIndex,
    this.tripLegCount,
    this.seriesId,
    this.currencyEditable,
    this.departureTimezone,
    this.trackingActive = false,
    this.hidden = false,
    this.parcelsSummary,
    this.otherDates = const [],
    this.departureStore,
    this.arrivalStore,
    this.carrier,
    this.carrierState,
  });

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) =>
      _$AnnouncementModelFromJson(json);

  Map<String, dynamic> toJson() => _$AnnouncementModelToJson(this);

  /// Trajet dédié : une part de la capacité est réservée à une négociation.
  bool get isDedicated => reservedKg > 0;

  /// Trajet vendu au kilo sans capacité fixe totale (mode "kilo libre").
  /// Toujours vrai quand `capacityUnit == 'KG_FREE'`.
  bool get isKgFree => capacityUnit == 'KG_FREE';

  /// Trajet complet : il n'accepte plus de demande, mais reste consultable.
  bool get isFull => status == 'FULL';

  /// Dépôt clos : la date limite (instant UTC) est passée, le back refuserait
  /// toute demande en 409 `handover-deadline-passed` (PROD-1R).
  bool isHandoverClosedAt(DateTime now) {
    final deadline = handoverDeadline;
    return deadline != null && deadline.toUtc().isBefore(now.toUtc());
  }

  bool get isHandoverClosed => isHandoverClosedAt(DateTime.now());

  /// Urgence effective : la valeur backend prime ; repli sur le calcul local
  /// depuis [departureDate] uniquement si absente (ancien backend).
  bool get isUrgent => urgent ?? isUrgentDate(departureDate);

  /// Étape d'un voyage à plusieurs étapes (FLUTTER-4D).
  bool get isTripLeg => tripGroupId != null;

  /// Cette carte représente une série : d'autres dates existent.
  bool get hasOtherDates => otherDates.isNotEmpty;

  /// Trajet de société dont le serveur sert le « Voyageur du trajet ».
  bool get isCompanyTrip => carrierState != null;
}

TripCarrierModel? _carrierFromJson(Object? json) =>
    json is Map<String, dynamic> && json['id'] is String
    ? TripCarrierModel.fromJson(json)
    : null;

Map<String, dynamic>? _carrierToJson(TripCarrierModel? carrier) =>
    carrier?.toJson();

Map<String, dynamic>? _parcelsSummaryToJson(TripParcelsSummary? s) =>
    s?.toJson();

String? _transportModeToWireOrNull(TransportMode? mode) =>
    mode == null ? null : transportModeToWire(mode);

List<AnnouncementGridItemModel> _gridItemsFromJson(List<dynamic>? json) =>
    (json ?? [])
        .map(
          (e) => AnnouncementGridItemModel.fromJson(e as Map<String, dynamic>),
        )
        .toList();

List<Map<String, dynamic>> _gridItemsToJson(
  List<AnnouncementGridItemModel> items,
) => items.map((e) => e.toJson()).toList();
