import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_form_state.dart';
import 'package:dony/features/matching/bloc/trip_content_rules.dart';
import 'package:dony/features/matching/bloc/trip_create_request.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:flutter/material.dart';

/// Contenus acceptés à envoyer au serveur pour [data].
///
/// « Autre » est remplacé par la précision du voyageur (virgules retirées, le
/// serveur découpe sur « , »). L'écran des contenus étant facultatif, « Autre »
/// sans précision n'est **pas** une erreur : il est simplement écarté.
List<String> acceptedContentForPublish(TripWizardData data) {
  final merged = acceptedContentWithPrecision(
    selected: data.accepted.toSet(),
    custom: const {},
    otherPrecision: data.otherPrecision,
  );
  return merged ?? data.accepted.where((c) => c != kOtherContentLabel).toList();
}

/// Contenus refusés envoyés au serveur : ceux cochés, sans « Autre » (jamais
/// proposé parmi les refus, écarté par précaution).
List<String> refusedContentForPublish(TripWizardData data) =>
    data.refused.where((c) => c != kOtherContentLabel).toList();

/// `MIXED` (prix par article + reste au kilo) quand le voyageur a inclus ses
/// prix par article, sauf si la grille du profil a été lue et qu'elle est
/// vide (un brouillon peut porter l'interrupteur allumé alors que la grille a
/// été vidée depuis). Une grille illisible ([gridLoaded] faux) ne retire pas
/// en silence les prix par article : le serveur tranche.
PricingMode wizardPricingMode({
  required bool itemPricesOn,
  required bool hasGrid,
  bool gridLoaded = true,
}) => itemPricesOn && (!gridLoaded || hasGrid)
    ? PricingMode.mixed
    : PricingMode.kg;

/// Devise du trajet : celle choisie (ou posée par l'écran du prix), à défaut
/// celle du pays de départ.
SupportedCurrency wizardCurrency(TripWizardData data) =>
    SupportedCurrency.fromCode(data.currency ?? '') ??
    tripCurrencyForCountry(data.departureCountryCode);

String _hhmm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Création d'un trajet depuis la saisie du parcours en étapes : toujours en
/// avion (`PLANE`), capacité en kilos exacts (`KG_EXACT`, les kilos saisis à
/// l'écran des kilos), même corps que l'ancien formulaire
/// ([buildTripCreateRequest]). Jamais `KG_FREE` : le serveur ne décompte alors
/// aucun kilo et ne ferme jamais le trajet, alors que l'écran demande « Combien
/// de kilos emportez-vous ? ».
///
/// La saisie doit être complète (villes, date et heure, adresses) : la
/// publication le vérifie avant. Une date limite choisie à la main part telle
/// quelle ; sinon celle d'office est recalculée avec [now]
/// ([defaultHandoverDeadline]) : la saisie a pu attendre et le défaut posé
/// alors être passé. Sans prix au kilo,
/// [fallbackPricePerKg] (prix conseillé), sinon 0.
AnnouncementCreateRequested buildWizardCreateRequest(
  TripWizardData d, {
  required String idempotencyKey,
  required bool saveAsDraft,
  required bool hasGrid,
  bool gridLoaded = true,
  required bool cardUsable,
  required bool mobileMoneyUsable,
  required DateTime now,
  double? fallbackPricePerKg,
}) {
  final departureDate = d.departureDate!;
  final departureTime = d.departureTime!;
  final arrivalTime = d.arrivalTime;
  final description = d.description.trim();
  return buildTripCreateRequest(
    TripCreateInput(
      idempotencyKey: idempotencyKey,
      departureCity: d.departureCity!.trim(),
      arrivalCity: d.arrivalCity!.trim(),
      departureCountryCode: d.departureCountryCode,
      arrivalCountryCode: d.arrivalCountryCode,
      departureDate: departureDate,
      departureTime: _hhmm(departureTime),
      arrivalTime: arrivalTime == null ? null : _hhmm(arrivalTime),
      arrivalDayOffset: arrivalTime == null ? 0 : d.arrivalDayOffset,
      pickupAddress: d.pickup!,
      deliveryAddress: d.delivery!,
      availableKg: d.availableKg,
      pricePerKg: d.pricePerKg ?? fallbackPricePerKg ?? 0,
      transportMode: TransportMode.plane,
      stops: d.stops,
      description: description.isEmpty ? null : description,
      acceptedContentTypes: acceptedContentForPublish(d),
      refusedTypes: refusedContentForPublish(d),
      acceptedPaymentMethods: acceptedPaymentMethods(
        cash: d.cash,
        card: d.card,
        cardUsable: cardUsable,
        mobileMoney: d.mobileMoney && mobileMoneyUsable,
      ),
      capacityUnit: CapacityUnit.custom,
      pricingMode: wizardPricingMode(
        itemPricesOn: d.itemPricesOn,
        hasGrid: hasGrid,
        gridLoaded: gridLoaded,
      ),
      handoverDeadline: d.handoverEdited && d.handoverDeadline != null
          ? d.handoverDeadline!
          : defaultHandoverDeadline(
              departureDate: departureDate,
              departureTime: departureTime,
              now: now,
            ),
      negotiable: d.negotiable,
      saveAsDraft: saveAsDraft,
      currency: wizardCurrency(d).code,
      carrierId: d.carrierId,
      fromAi: d.fromAi,
      analyticsFlow: 'wizard',
    ),
  );
}

/// Où renvoyer le voyageur quand le serveur refuse la création, et quel champ
/// y mettre en orange. `null` : l'erreur ne concerne pas un écran précis (le
/// message s'affiche seul).
({TripWizardStep step, Set<TripWizardField> fields})? wizardServerErrorTarget(
  AppException e,
) {
  switch (e.code) {
    case 'departure-store-locked':
      return (
        step: TripWizardStep.pickup,
        fields: {TripWizardField.pickupAddress},
      );
    case 'arrival-store-locked':
      return (
        step: TripWizardStep.delivery,
        fields: {TripWizardField.deliveryAddress},
      );
    case 'price-out-of-bounds':
    case 'invalid-price':
      return (step: TripWizardStep.price, fields: const {});
    case 'weekly-limit-reached':
      return (step: TripWizardStep.route, fields: const {});
    case 'departure-date-passed':
      return (
        step: TripWizardStep.when,
        fields: {TripWizardField.departureDate},
      );
    case 'handover-deadline-passed':
      return (
        step: TripWizardStep.when,
        fields: {TripWizardField.handoverDeadline},
      );
  }
  if (e is ValidationException) {
    final keys = e.errors?.keys ?? const <String>[];
    for (final key in keys) {
      final target = _fieldTarget(key.split(RegExp(r'[.\[]')).first);
      if (target != null) return target;
    }
  }
  return null;
}

/// Écran où renvoyer le voyageur pour [e] (voir [wizardServerErrorTarget]).
TripWizardStep? stepForServerError(AppException e) =>
    wizardServerErrorTarget(e)?.step;

({TripWizardStep step, Set<TripWizardField> fields})? _fieldTarget(
  String field,
) => switch (field) {
  'departureCity' || 'departureCountryCode' => (
    step: TripWizardStep.route,
    fields: {TripWizardField.departureCity},
  ),
  'arrivalCity' || 'arrivalCountryCode' => (
    step: TripWizardStep.route,
    fields: {TripWizardField.arrivalCity},
  ),
  'carrierId' => (step: TripWizardStep.route, fields: const {}),
  'departureDate' => (
    step: TripWizardStep.when,
    fields: {TripWizardField.departureDate},
  ),
  'departureTime' => (
    step: TripWizardStep.when,
    fields: {TripWizardField.departureTime},
  ),
  'handoverDeadline' => (
    step: TripWizardStep.when,
    fields: {TripWizardField.handoverDeadline},
  ),
  'arrivalTime' ||
  'arrivalDate' ||
  'stops' => (step: TripWizardStep.when, fields: const {}),
  'pickupAddress' || 'departureStoreId' => (
    step: TripWizardStep.pickup,
    fields: {TripWizardField.pickupAddress},
  ),
  'deliveryAddress' || 'arrivalStoreId' => (
    step: TripWizardStep.delivery,
    fields: {TripWizardField.deliveryAddress},
  ),
  // « Comment vous remettre le colis ? » est sur l'écran de l'arrivée.
  'description' => (step: TripWizardStep.delivery, fields: const {}),
  'availableKg' => (
    step: TripWizardStep.kilos,
    fields: {TripWizardField.availableKg},
  ),
  'capacityUnit' => (step: TripWizardStep.kilos, fields: const {}),
  'pricePerKg' ||
  'negotiable' => (step: TripWizardStep.price, fields: const {}),
  'pricingMode' => (step: TripWizardStep.itemPrices, fields: const {}),
  'acceptedContentTypes' ||
  'refusedTypes' => (step: TripWizardStep.content, fields: const {}),
  'acceptedPaymentMethods' => (
    step: TripWizardStep.summary,
    fields: {TripWizardField.paymentMethod},
  ),
  'currency' => (step: TripWizardStep.summary, fields: const {}),
  _ => null,
};
