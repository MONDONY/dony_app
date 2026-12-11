import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_form_state.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Règles pures partagées par l'ancien formulaire de trajet
// (`CreateTripScreen`) et le parcours en étapes : date limite de dépôt, moyens
// de paiement et corps de la requête de création. Aucune dépendance à un
// widget, un BLoC ou un `BuildContext`.

/// Instant du départ : jour et heure de départ. Sans heure de départ, la fin
/// du jour (23:59:59) : seul le jour se compare alors.
DateTime departureBound(DateTime departureDate, TimeOfDay? departureTime) {
  return departureTime == null
      ? DateTime(
          departureDate.year,
          departureDate.month,
          departureDate.day,
          23,
          59,
          59,
        )
      : DateTime(
          departureDate.year,
          departureDate.month,
          departureDate.day,
          departureTime.hour,
          departureTime.minute,
        );
}

/// Heure de repli d'un jour limite choisi sans heure : le jour du départ avec
/// une heure de départ connue donne l'heure de départ (le backend refuse une
/// limite postérieure au départ), tout autre cas la fin de journée (23:59).
DateTime fallbackHandoverDeadline(
  DateTime day, {
  DateTime? departureDate,
  TimeOfDay? departureTime,
}) {
  if (departureDate != null &&
      departureTime != null &&
      DateUtils.isSameDay(day, departureDate)) {
    return DateTime(
      day.year,
      day.month,
      day.day,
      departureTime.hour,
      departureTime.minute,
    );
  }
  return DateTime(day.year, day.month, day.day, 23, 59);
}

/// Vrai si [deadline] est postérieure au départ (jour et heure, ou fin du
/// jour sans heure de départ). Une limite pile à l'heure du départ est
/// valide.
bool isHandoverDeadlineInvalid(
  DateTime deadline, {
  required DateTime departureDate,
  TimeOfDay? departureTime,
}) => deadline.isAfter(departureBound(departureDate, departureTime));

/// Date limite de dépôt proposée d'office par le parcours en étapes : la veille
/// du départ à 20:00.
///
/// Si ce moment est déjà passé (avant [now]) ou tombe après le départ, repli
/// sur [fallbackHandoverDeadline] du jour du départ. Le résultat n'est jamais
/// avant [now] : si même le repli est passé (départ aujourd'hui, heure
/// dépassée), on rend [now] arrondi à la minute supérieure. Cette date reste
/// alors postérieure au départ : [isHandoverDeadlineInvalid] la signale, elle
/// n'est jamais corrigée en silence.
DateTime defaultHandoverDeadline({
  required DateTime departureDate,
  TimeOfDay? departureTime,
  required DateTime now,
}) {
  final eve = DateTime(
    departureDate.year,
    departureDate.month,
    departureDate.day - 1,
    20,
  );
  final bound = departureBound(departureDate, departureTime);
  final DateTime chosen;
  if (eve.isBefore(now) || eve.isAfter(bound)) {
    chosen = fallbackHandoverDeadline(
      DateUtils.dateOnly(departureDate),
      departureDate: departureDate,
      departureTime: departureTime,
    );
  } else {
    chosen = eve;
  }
  return chosen.isBefore(now) ? _ceilToMinute(now) : chosen;
}

DateTime _ceilToMinute(DateTime t) {
  final floored = DateTime(t.year, t.month, t.day, t.hour, t.minute);
  return floored == t ? t : floored.add(const Duration(minutes: 1));
}

/// Moyens de paiement envoyés à la publication. `STRIPE` seulement si la carte
/// est cochée ET utilisable (compte Stripe complet, devise éligible). La liste
/// peut être vide : l'appelant arrête alors la publication au lieu d'ajouter
/// les espèces en silence.
List<String> acceptedPaymentMethods({
  required bool cash,
  required bool card,
  required bool cardUsable,
  required bool mobileMoney,
}) => [
  if (card && cardUsable) 'STRIPE',
  if (cash) 'CASH',
  if (mobileMoney) 'MOBILE_MONEY',
];

/// Tout ce qu'il faut pour construire un [AnnouncementCreateRequested].
class TripCreateInput {
  const TripCreateInput({
    required this.idempotencyKey,
    required this.departureCity,
    required this.arrivalCity,
    this.departureCountryCode,
    this.arrivalCountryCode,
    required this.departureDate,
    required this.departureTime,
    this.arrivalTime,
    this.arrivalDayOffset = 0,
    required this.pickupAddress,
    required this.deliveryAddress,
    required this.availableKg,
    required this.pricePerKg,
    required this.transportMode,
    this.stops,
    this.description,
    required this.acceptedContentTypes,
    required this.refusedTypes,
    required this.acceptedPaymentMethods,
    required this.capacityUnit,
    required this.pricingMode,
    required this.handoverDeadline,
    this.negotiable = false,
    this.saveAsDraft = false,
    required this.currency,
    this.fromAi = false,
    this.analyticsFlow,
    this.carrierId,
  });

  final String idempotencyKey;
  final String departureCity;
  final String arrivalCity;
  final String? departureCountryCode;
  final String? arrivalCountryCode;
  final DateTime departureDate;

  /// `HH:mm`.
  final String departureTime;

  /// `HH:mm`, facultative.
  final String? arrivalTime;

  /// Jours entre le départ et l'arrivée : `arrivalDate` n'est envoyée que si
  /// une heure d'arrivée est renseignée et que le décalage est positif.
  final int arrivalDayOffset;
  final AddressData pickupAddress;
  final AddressData deliveryAddress;
  final double availableKg;
  final double pricePerKg;
  final TransportMode transportMode;

  /// Escales : ne partent que pour l'avion ([supportsStops]).
  final TripStops? stops;
  final String? description;
  final List<String> acceptedContentTypes;
  final List<String> refusedTypes;
  final List<String> acceptedPaymentMethods;
  final CapacityUnit capacityUnit;

  /// `mixed` (prix par article + reste au kilo) part en `MIXED`, `kg` en `KG`.
  final PricingMode pricingMode;
  final DateTime handoverDeadline;
  final bool negotiable;
  final bool saveAsDraft;
  final String currency;
  final bool fromAi;

  /// Propriété analytics `flow` (voir `AnnouncementCreateRequested`).
  final String? analyticsFlow;
  final String? carrierId;
}

/// Corps de la création d'un trajet, identique pour l'ancien formulaire et le
/// parcours en étapes. Calcule `arrivalDate`, les identifiants de magasin
/// (`storeIdOf`), le mode de tarification en clair, l'unité de capacité en
/// clair et les escales (avion seulement).
AnnouncementCreateRequested buildTripCreateRequest(TripCreateInput input) {
  final arrivalDate = input.arrivalTime != null && input.arrivalDayOffset > 0
      ? DateFormat('yyyy-MM-dd').format(
          DateUtils.dateOnly(
            input.departureDate,
          ).add(Duration(days: input.arrivalDayOffset)),
        )
      : null;
  return AnnouncementCreateRequested(
    idempotencyKey: input.idempotencyKey,
    departureCity: input.departureCity,
    arrivalCity: input.arrivalCity,
    departureCountryCode: input.departureCountryCode,
    arrivalCountryCode: input.arrivalCountryCode,
    departureDate: input.departureDate,
    departureTime: input.departureTime,
    arrivalTime: input.arrivalTime,
    arrivalDate: arrivalDate,
    pickupAddress: input.pickupAddress,
    deliveryAddress: input.deliveryAddress,
    availableKg: input.availableKg,
    pricePerKg: input.pricePerKg,
    transportMode: input.transportMode,
    stops: supportsStops(input.transportMode) ? input.stops : null,
    description: input.description,
    acceptedContentTypes: input.acceptedContentTypes,
    refusedTypes: input.refusedTypes,
    acceptedPaymentMethods: input.acceptedPaymentMethods,
    capacityUnit: input.capacityUnit.toWire(),
    pricingMode: input.pricingMode == PricingMode.mixed ? 'MIXED' : 'KG',
    handoverDeadline: input.handoverDeadline,
    negotiable: input.negotiable,
    saveAsDraft: input.saveAsDraft,
    currency: input.currency,
    fromAi: input.fromAi,
    analyticsFlow: input.analyticsFlow,
    departureStoreId: storeIdOf(input.pickupAddress),
    arrivalStoreId: storeIdOf(input.deliveryAddress),
    carrierId: input.carrierId,
  );
}
