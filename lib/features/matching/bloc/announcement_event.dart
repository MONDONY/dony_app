import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/matching/data/models/trip_leg_draft.dart';
import 'package:dony/features/matching/data/models/trip_reschedule_result.dart';
import 'package:dony/features/matching/data/models/trip_stops.dart';
import 'package:dony/features/matching/data/models/trip_store_update.dart';

export 'package:dony/features/matching/data/models/transport_mode.dart';
export 'package:dony/features/matching/data/models/trip_stops.dart';
export 'package:dony/features/matching/data/models/trip_store_update.dart';

abstract class AnnouncementEvent {}

class AnnouncementCreateRequested extends AnnouncementEvent {
  /// Clé d'idempotence de la tentative de création (en-tête
  /// `Idempotency-Key`), décidée par le formulaire : voir `TripCreationKeys`.
  /// Ne part jamais dans l'analytics ni dans les logs.
  final String idempotencyKey;
  final String departureCity;
  final String arrivalCity;
  final String? departureCountryCode;
  final String? arrivalCountryCode;
  final DateTime departureDate;
  final String? departureTime;
  final String? arrivalTime;
  final String? arrivalDate;
  final AddressData pickupAddress;
  final AddressData deliveryAddress;
  final double availableKg;
  final double pricePerKg;
  final TransportMode transportMode;

  /// Escales (FLUTTER-GE), avion uniquement ; `null` = non renseigné.
  final TripStops? stops;
  final String? description;
  final List<String> acceptedContentTypes;
  final List<String> refusedTypes;

  /// Carte et espèces par défaut : les espèces sont cochées d'office à la
  /// création d'un trajet, la carte reste retenue quand elle est disponible.
  final List<String> acceptedPaymentMethods;
  final String? capacityUnit;
  final String pricingMode;
  final DateTime handoverDeadline;

  /// Le voyageur ouvre son trajet aux propositions de prix des expéditeurs.
  final bool negotiable;
  final bool saveAsDraft;

  /// Devise choisie pour l'annonce (code ISO, ex. `USD`). `null` → l'API
  /// retombe sur la devise du portefeuille du créateur.
  final String? currency;

  /// Formulaire rempli par « Créer avec l'IA » (propriété analytics `from_ai`).
  final bool fromAi;

  /// Parcours d'origine, pour l'analytics seulement (propriété `flow` de
  /// `announcement_created`) : `wizard` pour le parcours en six écrans.
  /// `null` (ancien formulaire) : propriété absente, mesure inchangée. Ne
  /// part jamais dans la requête.
  final String? analyticsFlow;

  /// Trajet de société : magasins choisis dans « Mes magasins » et
  /// « Voyageur du trajet ». `null` : rien de choisi, corps d'avant.
  final String? departureStoreId;
  final String? arrivalStoreId;
  final String? carrierId;

  AnnouncementCreateRequested({
    required this.idempotencyKey,
    required this.departureCity,
    required this.arrivalCity,
    this.departureCountryCode,
    this.arrivalCountryCode,
    required this.departureDate,
    this.departureTime,
    this.arrivalTime,
    this.arrivalDate,
    required this.pickupAddress,
    required this.deliveryAddress,
    required this.availableKg,
    required this.pricePerKg,
    required this.transportMode,
    this.stops,
    this.description,
    this.acceptedContentTypes = const [],
    this.refusedTypes = const [],
    this.acceptedPaymentMethods = const ['STRIPE', 'CASH'],
    this.capacityUnit,
    this.pricingMode = 'KG',
    required this.handoverDeadline,
    this.negotiable = false,
    this.saveAsDraft = false,
    this.currency,
    this.fromAi = false,
    this.analyticsFlow,
    this.departureStoreId,
    this.arrivalStoreId,
    this.carrierId,
  });
}

/// Publie un trajet précédemment sauvegardé en brouillon (statut DRAFT → ACTIVE).
class AnnouncementPublishRequested extends AnnouncementEvent {
  final String id;
  AnnouncementPublishRequested(this.id);
}

class AnnouncementUnpublishRequested extends AnnouncementEvent {
  final String id;
  AnnouncementUnpublishRequested(this.id);
}

/// « Cacher le trajet » : le trajet (avec colis) quitte la recherche sans
/// changer de statut.
class AnnouncementHideRequested extends AnnouncementEvent {
  final String id;
  AnnouncementHideRequested(this.id);
}

/// « Afficher le trajet » : un trajet caché réapparaît dans la recherche.
class AnnouncementShowRequested extends AnnouncementEvent {
  final String id;
  AnnouncementShowRequested(this.id);
}

class AnnouncementListRequested extends AnnouncementEvent {}

class AnnouncementDetailRequested extends AnnouncementEvent {
  final String id;

  /// Relecture silencieuse d'un trajet déjà affiché (retour d'un autre
  /// écran que l'utilisateur n'a pas ouvert pour le modifier) : ni
  /// `AnnouncementLoading`, ni erreur, ni `AnnouncementNotFound`. Un échec
  /// garde le trajet affiché, sans message ni sortie de l'écran.
  final bool silent;

  AnnouncementDetailRequested(this.id, {this.silent = false});
}

/// Page suivante de la dernière recherche (défilement en bas de la liste
/// d'accueil). Sans effet si rien ne reste à charger ou si une page est déjà
/// en cours.
class AnnouncementSearchMoreRequested extends AnnouncementEvent {}

class AnnouncementSearchRequested extends AnnouncementEvent {
  final String? departureCity;
  final String? arrivalCity;
  final DateTime? departureDateFrom;
  final DateTime? departureDateTo;
  final double? minAvailableKg;
  final double? maxAvailableKg;
  final double? maxPricePerKg;
  final bool? gpProOnly;
  final double? minRating;
  final bool? weekendOnly;
  final TransportMode? transportMode;
  final bool? kycVerifiedOnly;
  final String? contentType;
  final double? userLat;
  final double? userLng;
  final double? radiusKm;
  final String sortBy; // score | date | price
  final String sortDir; // asc | desc
  /// Filtre serveur « annonces urgentes » (`urgent=true`) — jamais `false`
  /// envoyé explicitement, seulement présent ou absent côté datasource.
  final bool? urgent;

  /// Escales maximum (FLUTTER-GD) : 0 direct uniquement, 1 au plus une
  /// escale ; `null` = peu importe.
  final int? maxStops;

  /// Moyens de paiement recherchés (FLUTTER-G0), valeurs API (`STRIPE`,
  /// `CASH`, `MOBILE_MONEY`) ; `null` ou vide = tous.
  final List<String>? paymentMethods;

  AnnouncementSearchRequested({
    this.departureCity,
    this.arrivalCity,
    this.departureDateFrom,
    this.departureDateTo,
    this.minAvailableKg,
    this.maxAvailableKg,
    this.maxPricePerKg,
    this.gpProOnly,
    this.minRating,
    this.weekendOnly,
    this.transportMode,
    this.kycVerifiedOnly,
    this.contentType,
    this.userLat,
    this.userLng,
    this.radiusKm,
    this.sortBy = 'score',
    this.sortDir = 'asc',
    this.urgent,
    this.maxStops,
    this.paymentMethods,
  });
}

class AnnouncementDeleteRequested extends AnnouncementEvent {
  final String id;

  /// Étapes suivantes du même voyage que le voyageur a choisi d'annuler aussi
  /// (FLUTTER-4D). Supprimées après [id], une par une et sans bloquer : une
  /// étape refusée (colis déjà accepté) reste en place et est comptée.
  final List<String> followingLegIds;

  AnnouncementDeleteRequested(this.id, {this.followingLegIds = const []});
}

/// Publication d'un voyage à plusieurs étapes (FLUTTER-4D) : [first] est le
/// trajet du formulaire, [legs] les étapes ajoutées. Chaque étape reprend du
/// premier trajet tout ce qu'elle ne redéfinit pas (mode de transport,
/// contenus, paiements, devise…).
class AnnouncementTripCreateRequested extends AnnouncementEvent {
  final AnnouncementCreateRequested first;
  final List<TripLegDraft> legs;

  AnnouncementTripCreateRequested({required this.first, required this.legs});

  /// Clé d'idempotence du voyage : celle du premier trajet du formulaire.
  String get idempotencyKey => first.idempotencyKey;
}

/// Marquage groupé « Arrivé à destination » : passe le trajet à ARRIVED et
/// enregistre en une fois des instructions de retrait optionnelles.
class AnnouncementTripMarkArrivedRequested extends AnnouncementEvent {
  final String announcementId;
  final String? arrivalInstructions;

  AnnouncementTripMarkArrivedRequested({
    required this.announcementId,
    this.arrivalInstructions,
  });
}

/// Édition des instructions de retrait après le marquage initial.
class AnnouncementArrivalInstructionsUpdateRequested extends AnnouncementEvent {
  final String announcementId;
  final String arrivalInstructions;

  AnnouncementArrivalInstructionsUpdateRequested({
    required this.announcementId,
    required this.arrivalInstructions,
  });
}

class AnnouncementUpdateRequested extends AnnouncementEvent {
  final String id;
  final String departureCity;
  final String arrivalCity;
  final String? departureCountryCode;
  final String? arrivalCountryCode;
  final DateTime departureDate;
  final String? departureTime;
  final String? arrivalTime;
  final String? arrivalDate;
  final AddressData pickupAddress;
  final AddressData deliveryAddress;
  final double availableKg;
  final double pricePerKg;
  final TransportMode transportMode;

  /// Escales (FLUTTER-GE), avion uniquement ; `null` = non renseigné.
  final TripStops? stops;
  final String? description;
  final List<String> acceptedContentTypes;
  final List<String> refusedTypes;
  final List<String> acceptedPaymentMethods;
  final String? capacityUnit;
  final String pricingMode;
  final DateTime handoverDeadline;

  /// Le voyageur ouvre son trajet aux propositions de prix des expéditeurs.
  final bool negotiable;

  /// Nouvelle devise (code ISO), envoyée seulement quand le propriétaire l'a
  /// changée sur un trajet encore modifiable (`currencyEditable`, FLUTTER-KV).
  /// `null` : le serveur garde la devise actuelle.
  final String? currency;

  /// Magasins changés ou retirés ; [TripStoreUpdate.none] : inchangés.
  final TripStoreUpdate stores;

  AnnouncementUpdateRequested({
    required this.id,
    required this.departureCity,
    required this.arrivalCity,
    this.departureCountryCode,
    this.arrivalCountryCode,
    required this.departureDate,
    this.departureTime,
    this.arrivalTime,
    this.arrivalDate,
    required this.pickupAddress,
    required this.deliveryAddress,
    required this.availableKg,
    required this.pricePerKg,
    required this.transportMode,
    this.stops,
    this.description,
    this.acceptedContentTypes = const [],
    this.refusedTypes = const [],
    this.acceptedPaymentMethods = const ['STRIPE', 'CASH'],
    this.capacityUnit,
    this.pricingMode = 'KG',
    required this.handoverDeadline,
    this.negotiable = false,
    this.currency,
    this.stores = TripStoreUpdate.none,
  });
}

/// Report du trajet par son voyageur (vol annulé, voyage repoussé).
class AnnouncementRescheduleRequested extends AnnouncementEvent {
  final String announcementId;
  final DateTime departureDate;
  final String departureTime;
  final String? arrivalDate;
  final String? arrivalTime;
  final DateTime handoverDeadline;
  final TripRescheduleReason reason;
  final String? note;

  AnnouncementRescheduleRequested({
    required this.announcementId,
    required this.departureDate,
    required this.departureTime,
    this.arrivalDate,
    this.arrivalTime,
    required this.handoverDeadline,
    required this.reason,
    this.note,
  });
}
