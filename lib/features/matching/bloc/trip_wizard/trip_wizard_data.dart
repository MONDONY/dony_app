import 'package:dony/features/matching/bloc/trip_create_request.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/trip_stops.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Les écrans du parcours « Publier un trajet ». `index + 1` est le numéro
/// d'écran annoncé au lecteur d'écran et envoyé à l'analytics.
///
/// [pickup] : adresse de remise des colis, dans la ville de départ.
/// [delivery] : adresse où l'on récupère les colis, dans la ville d'arrivée,
/// et modalités de remise (« Comment vous remettre le colis ? »).
/// [kilos] : kilos emportés. [price] : prix au kilo et propositions de prix.
/// [itemPrices] : prix par article (facultatif). [content] : contenus
/// acceptés et refusés (facultatif).
enum TripWizardStep {
  route,
  when,
  pickup,
  delivery,
  kilos,
  price,
  itemPrices,
  content,
  summary,
}

/// Nombre d'écrans du parcours.
const int kTripWizardStepCount = 9;

/// Champ qu'un écran peut signaler comme manquant, dans l'ordre d'affichage.
enum TripWizardField {
  // Écran 1 : où allez-vous
  departureCity,
  arrivalCity,
  // Écran 2 : quand partez-vous
  departureDate,
  departureTime,
  // Date limite de remise postérieure au départ (jamais « absente » : elle est
  // préremplie).
  handoverDeadline,
  // Écran 3 : où vous remet-on les colis
  pickupAddress,
  // Écran 4 : où récupère-t-on les colis
  deliveryAddress,
  // Écran 5 : kilos
  availableKg,
  // Récapitulatif : paiement
  paymentMethod,
}

/// Valeur sentinelle de [TripWizardData.copyWith] : distingue « champ omis »
/// (on garde la valeur) de « null explicite » (on efface la valeur).
const Object _keep = Object();

/// Tout ce que le voyageur a saisi dans le parcours. Immuable : le cubit la
/// remplace à chaque modification. Aucune dépendance à un widget.
@immutable
class TripWizardData extends Equatable {
  const TripWizardData({
    this.departureCity,
    this.departureCountryCode,
    this.arrivalCity,
    this.arrivalCountryCode,
    this.departureDate,
    this.departureTime,
    this.handoverDeadline,
    this.handoverEdited = false,
    this.arrivalTime,
    this.arrivalDayOffset = 0,
    this.stops,
    this.recurrence,
    this.pickup,
    this.delivery,
    this.description = '',
    this.availableKg = 23,
    this.pricePerKg,
    this.priceTouched = false,
    this.itemPricesOn = false,
    this.negotiable = true,
    this.accepted = const [],
    this.refused = const [],
    this.otherPrecision = '',
    this.cash = true,
    this.card = true,
    this.mobileMoney = false,
    this.currency,
    this.currencyChosen = false,
    this.carrierId,
    this.fromAi = false,
  });

  final String? departureCity;
  final String? departureCountryCode;
  final String? arrivalCity;
  final String? arrivalCountryCode;

  /// Jour du départ, sans heure.
  final DateTime? departureDate;
  final TimeOfDay? departureTime;

  /// Date limite de remise des colis. Suit le départ tant que
  /// [handoverEdited] est faux.
  final DateTime? handoverDeadline;

  /// Le voyageur a choisi lui-même la date limite : elle ne suit plus le
  /// départ.
  final bool handoverEdited;

  /// Heure d'arrivée (facultative) et décalage en jours après le départ.
  final TimeOfDay? arrivalTime;
  final int arrivalDayOffset;
  final TripStops? stops;

  /// Rythme d'un trajet régulier ; `null` : trajet unique.
  final TripRecurrenceFrequency? recurrence;

  /// Adresse où l'on remet les colis (ville de départ) et où on les
  /// récupère (ville d'arrivée).
  final AddressData? pickup;
  final AddressData? delivery;

  /// « Comment vous remettre le colis ? », envoyé dans `description`.
  final String description;

  /// Kilos disponibles.
  final double availableKg;

  /// Prix au kilo ; `null` tant que le prix conseillé n'est pas chargé.
  final double? pricePerKg;

  /// Le voyageur a touché au prix : le prix conseillé ne l'écrase plus.
  final bool priceTouched;

  /// Les prix par article du profil sont inclus dans ce trajet.
  final bool itemPricesOn;
  final bool negotiable;

  /// Contenus acceptés / refusés (clés du catalogue) et précision de
  /// « Autre ».
  final List<String> accepted;
  final List<String> refused;
  final String otherPrecision;

  /// Moyens de paiement choisis.
  final bool cash;
  final bool card;
  final bool mobileMoney;

  /// Code ISO de la devise ; `null` : celle du pays de départ.
  final String? currency;

  /// Le voyageur a choisi lui-même la devise (« Changer » du
  /// récapitulatif) : le changement de pays de départ ne la remplace plus.
  final bool currencyChosen;

  /// Porteur du trajet (société) ; `null` : la société elle-même.
  final String? carrierId;

  /// Saisie remplie par « Créer avec l'IA » : la création le mesure
  /// (`announcement_created.from_ai`).
  final bool fromAi;

  TripWizardData copyWith({
    Object? departureCity = _keep,
    Object? departureCountryCode = _keep,
    Object? arrivalCity = _keep,
    Object? arrivalCountryCode = _keep,
    Object? departureDate = _keep,
    Object? departureTime = _keep,
    Object? handoverDeadline = _keep,
    bool? handoverEdited,
    Object? arrivalTime = _keep,
    int? arrivalDayOffset,
    Object? stops = _keep,
    Object? recurrence = _keep,
    Object? pickup = _keep,
    Object? delivery = _keep,
    String? description,
    double? availableKg,
    Object? pricePerKg = _keep,
    bool? priceTouched,
    bool? itemPricesOn,
    bool? negotiable,
    List<String>? accepted,
    List<String>? refused,
    String? otherPrecision,
    bool? cash,
    bool? card,
    bool? mobileMoney,
    Object? currency = _keep,
    bool? currencyChosen,
    Object? carrierId = _keep,
    bool? fromAi,
  }) {
    return TripWizardData(
      departureCity: identical(departureCity, _keep)
          ? this.departureCity
          : departureCity as String?,
      departureCountryCode: identical(departureCountryCode, _keep)
          ? this.departureCountryCode
          : departureCountryCode as String?,
      arrivalCity: identical(arrivalCity, _keep)
          ? this.arrivalCity
          : arrivalCity as String?,
      arrivalCountryCode: identical(arrivalCountryCode, _keep)
          ? this.arrivalCountryCode
          : arrivalCountryCode as String?,
      departureDate: identical(departureDate, _keep)
          ? this.departureDate
          : departureDate as DateTime?,
      departureTime: identical(departureTime, _keep)
          ? this.departureTime
          : departureTime as TimeOfDay?,
      handoverDeadline: identical(handoverDeadline, _keep)
          ? this.handoverDeadline
          : handoverDeadline as DateTime?,
      handoverEdited: handoverEdited ?? this.handoverEdited,
      arrivalTime: identical(arrivalTime, _keep)
          ? this.arrivalTime
          : arrivalTime as TimeOfDay?,
      arrivalDayOffset: arrivalDayOffset ?? this.arrivalDayOffset,
      stops: identical(stops, _keep) ? this.stops : stops as TripStops?,
      recurrence: identical(recurrence, _keep)
          ? this.recurrence
          : recurrence as TripRecurrenceFrequency?,
      pickup: identical(pickup, _keep) ? this.pickup : pickup as AddressData?,
      delivery: identical(delivery, _keep)
          ? this.delivery
          : delivery as AddressData?,
      description: description ?? this.description,
      availableKg: availableKg ?? this.availableKg,
      pricePerKg: identical(pricePerKg, _keep)
          ? this.pricePerKg
          : pricePerKg as double?,
      priceTouched: priceTouched ?? this.priceTouched,
      itemPricesOn: itemPricesOn ?? this.itemPricesOn,
      negotiable: negotiable ?? this.negotiable,
      accepted: accepted ?? this.accepted,
      refused: refused ?? this.refused,
      otherPrecision: otherPrecision ?? this.otherPrecision,
      cash: cash ?? this.cash,
      card: card ?? this.card,
      mobileMoney: mobileMoney ?? this.mobileMoney,
      currency: identical(currency, _keep)
          ? this.currency
          : currency as String?,
      currencyChosen: currencyChosen ?? this.currencyChosen,
      carrierId: identical(carrierId, _keep)
          ? this.carrierId
          : carrierId as String?,
      fromAi: fromAi ?? this.fromAi,
    );
  }

  /// Clés figées : un brouillon enregistré par une version de l'app doit
  /// rester lisible par la suivante.
  Map<String, dynamic> toJson() => {
    'departureCity': departureCity,
    'departureCountryCode': departureCountryCode,
    'arrivalCity': arrivalCity,
    'arrivalCountryCode': arrivalCountryCode,
    'departureDate': departureDate?.toIso8601String(),
    'departureTime': _timeToWire(departureTime),
    'handoverDeadline': handoverDeadline?.toIso8601String(),
    'handoverEdited': handoverEdited,
    'arrivalTime': _timeToWire(arrivalTime),
    'arrivalDayOffset': arrivalDayOffset,
    'stops': tripStopsToWire(stops),
    'recurrence': recurrence?.wire,
    'pickup': pickup?.toJson(),
    'delivery': delivery?.toJson(),
    'description': description,
    'availableKg': availableKg,
    'pricePerKg': pricePerKg,
    'priceTouched': priceTouched,
    'itemPricesOn': itemPricesOn,
    'negotiable': negotiable,
    'accepted': accepted,
    'refused': refused,
    'otherPrecision': otherPrecision,
    'cash': cash,
    'card': card,
    'mobileMoney': mobileMoney,
    'currency': currency,
    'currencyChosen': currencyChosen,
    'carrierId': carrierId,
    'fromAi': fromAi,
  };

  /// Lecture tolérante : une clé absente ou d'un type inattendu retombe sur
  /// la valeur par défaut.
  factory TripWizardData.fromJson(Map<String, dynamic> json) {
    const d = TripWizardData();
    return TripWizardData(
      departureCity: _string(json['departureCity']),
      departureCountryCode: _string(json['departureCountryCode']),
      arrivalCity: _string(json['arrivalCity']),
      arrivalCountryCode: _string(json['arrivalCountryCode']),
      departureDate: _date(json['departureDate']),
      departureTime: _timeFromWire(json['departureTime']),
      handoverDeadline: _date(json['handoverDeadline']),
      handoverEdited: _bool(json['handoverEdited'], d.handoverEdited),
      arrivalTime: _timeFromWire(json['arrivalTime']),
      arrivalDayOffset: json['arrivalDayOffset'] is num
          ? (json['arrivalDayOffset'] as num).toInt()
          : d.arrivalDayOffset,
      stops: tripStopsFromWire(json['stops']),
      recurrence: TripRecurrenceFrequency.fromWire(json['recurrence']),
      pickup: _address(json['pickup']),
      delivery: _address(json['delivery']),
      description: _string(json['description']) ?? d.description,
      availableKg: json['availableKg'] is num
          ? (json['availableKg'] as num).toDouble()
          : d.availableKg,
      pricePerKg: json['pricePerKg'] is num
          ? (json['pricePerKg'] as num).toDouble()
          : null,
      priceTouched: _bool(json['priceTouched'], d.priceTouched),
      itemPricesOn: _bool(json['itemPricesOn'], d.itemPricesOn),
      negotiable: _bool(json['negotiable'], d.negotiable),
      accepted: _strings(json['accepted']),
      refused: _strings(json['refused']),
      otherPrecision: _string(json['otherPrecision']) ?? d.otherPrecision,
      cash: _bool(json['cash'], d.cash),
      card: _bool(json['card'], d.card),
      mobileMoney: _bool(json['mobileMoney'], d.mobileMoney),
      currency: _string(json['currency']),
      currencyChosen: _bool(json['currencyChosen'], d.currencyChosen),
      carrierId: _string(json['carrierId']),
      fromAi: _bool(json['fromAi'], d.fromAi),
    );
  }

  @override
  List<Object?> get props => [
    departureCity,
    departureCountryCode,
    arrivalCity,
    arrivalCountryCode,
    departureDate,
    departureTime,
    handoverDeadline,
    handoverEdited,
    arrivalTime,
    arrivalDayOffset,
    stops,
    recurrence,
    pickup,
    delivery,
    description,
    availableKg,
    pricePerKg,
    priceTouched,
    itemPricesOn,
    negotiable,
    accepted,
    refused,
    otherPrecision,
    cash,
    card,
    mobileMoney,
    currency,
    currencyChosen,
    carrierId,
    fromAi,
  ];
}

String? _string(Object? raw) => raw is String ? raw : null;

bool _bool(Object? raw, bool fallback) => raw is bool ? raw : fallback;

List<String> _strings(Object? raw) => raw is List
    ? [
        for (final e in raw)
          if (e is String) e,
      ]
    : const [];

DateTime? _date(Object? raw) => raw is String ? DateTime.tryParse(raw) : null;

AddressData? _address(Object? raw) {
  if (raw is! Map) return null;
  try {
    return AddressData.fromJson(Map<String, dynamic>.from(raw));
  } on Object {
    return null;
  }
}

String? _timeToWire(TimeOfDay? t) => t == null
    ? null
    : '${t.hour.toString().padLeft(2, '0')}:'
          '${t.minute.toString().padLeft(2, '0')}';

TimeOfDay? _timeFromWire(Object? raw) {
  if (raw is! String) return null;
  final parts = raw.split(':');
  if (parts.length < 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
    return null;
  }
  return TimeOfDay(hour: h, minute: m);
}

/// La date limite de remise est choisie et tombe après le départ. Une date
/// limite absente ne bloque jamais : elle est préremplie.
bool _handoverAfterDeparture(TripWizardData d) {
  final deadline = d.handoverDeadline;
  final day = d.departureDate;
  if (deadline == null || day == null) return false;
  return isHandoverDeadlineInvalid(
    deadline,
    departureDate: day,
    departureTime: d.departureTime,
  );
}

/// Champs obligatoires encore vides à l'écran [step], dans l'ordre
/// d'affichage. Les écrans du prix au kilo, des prix par article et des
/// contenus n'en ont jamais. Au récapitulatif,
/// [TripWizardField.paymentMethod]
/// manque quand aucun moyen n'est utilisable : la carte ne compte que si
/// [cardUsable], le mobile money que si [mobileMoneyUsable].
List<TripWizardField> missingFieldsFor(
  TripWizardStep step,
  TripWizardData d, {
  required bool cardUsable,
  required bool mobileMoneyUsable,
}) {
  bool blank(String? s) => s == null || s.trim().isEmpty;
  switch (step) {
    case TripWizardStep.route:
      return [
        if (blank(d.departureCity)) TripWizardField.departureCity,
        if (blank(d.arrivalCity)) TripWizardField.arrivalCity,
      ];
    case TripWizardStep.when:
      return [
        if (d.departureDate == null) TripWizardField.departureDate,
        if (d.departureTime == null) TripWizardField.departureTime,
        if (_handoverAfterDeparture(d)) TripWizardField.handoverDeadline,
      ];
    case TripWizardStep.pickup:
      return [if (d.pickup == null) TripWizardField.pickupAddress];
    case TripWizardStep.delivery:
      return [if (d.delivery == null) TripWizardField.deliveryAddress];
    case TripWizardStep.kilos:
      return [if (d.availableKg <= 0) TripWizardField.availableKg];
    // Le prix au kilo est prérempli (prix conseillé), les prix par article
    // et les contenus sont facultatifs.
    case TripWizardStep.price:
    case TripWizardStep.itemPrices:
    case TripWizardStep.content:
      return const [];
    case TripWizardStep.summary:
      final usable =
          d.cash ||
          (d.card && cardUsable) ||
          (d.mobileMoney && mobileMoneyUsable);
      return [if (!usable) TripWizardField.paymentMethod];
  }
}
