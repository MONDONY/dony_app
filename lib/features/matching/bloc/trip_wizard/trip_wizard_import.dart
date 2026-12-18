import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/data/models/trip_form_draft.dart';
import 'package:dony/features/matching/data/models/trip_leg_draft.dart';
import 'package:dony/features/trip_templates/data/models/trip_template.dart';
import 'package:flutter/material.dart';

/// Saisie reprise, écran sur lequel le parcours s'ouvre, et si la reprise a
/// déjà tranché les prix par article (sinon la valeur d'office du GP Pro ou de
/// la société avec une grille s'applique encore).
typedef TripWizardImport = ({
  TripWizardData data,
  TripWizardStep step,
  bool itemPricesSettled,
});

/// Écran d'ouverture d'une saisie reprise : le récapitulatif si les écrans
/// d'avant sont complets, sinon le premier écran incomplet. Le moyen de paiement
/// se règle au récapitulatif : il n'avance pas l'ouverture.
TripWizardStep openingStepFor(TripWizardData data) {
  for (final step in TripWizardStep.values) {
    if (step == TripWizardStep.summary) break;
    final missing = missingFieldsFor(
      step,
      data,
      cardUsable: true,
      mobileMoneyUsable: true,
    );
    if (missing.isNotEmpty) return step;
  }
  return TripWizardStep.summary;
}

/// Prix au kilo conseillé tant que la route n'a pas répondu : la médiane
/// embarquée de la devise (dans les bornes du sélecteur).
double fallbackSuggestedPrice(SupportedCurrency currency) =>
    TripPriceSuggestionState(currency: currency).suggestedPricePerKg;

/// Modèle de trajet repris dans le parcours en étapes. Conversions
/// silencieuses (le parcours ne connaît que l'avion en kilos libres) :
/// bateau ou route → avion (le mode n'est pas gardé, la publication envoie
/// toujours `PLANE`) ; valise 23 / 32 kg → 23 / 32 kg libres ; modèle sans
/// prix au kilo (grille seule) → [suggestedPricePerKg] et prix par article
/// inclus. Les dates restent à choisir.
TripWizardImport importTemplate(
  TripTemplate t, {
  required double suggestedPricePerKg,
}) {
  final price = t.pricePerKg;
  final data = TripWizardData(
    departureCity: t.departureCity,
    departureCountryCode: t.departureCountryCode,
    arrivalCity: t.arrivalCity,
    arrivalCountryCode: t.arrivalCountryCode,
    departureTime: _time(t.departureTime),
    arrivalTime: _time(t.arrivalTime),
    arrivalDayOffset: t.arrivalTime == null ? 0 : t.arrivalDayOffset,
    pickup: t.pickupAddress,
    delivery: t.deliveryAddress,
    description: t.description ?? '',
    availableKg: _kg(t.capacityUnit, t.availableKg.toDouble()),
    pricePerKg: price ?? suggestedPricePerKg,
    // Prix du modèle : un choix du voyageur, le prix conseillé ne l'écrase
    // pas. Sans prix : il suit la route.
    priceTouched: price != null,
    itemPricesOn: price == null || t.pricingMode == 'MIXED',
    negotiable: t.negotiable,
    accepted: List.of(t.acceptedCategories),
    refused: List.of(t.refusedTypes),
    cash: t.acceptedPaymentMethods.contains('CASH'),
    card: t.acceptedPaymentMethods.contains('STRIPE'),
    mobileMoney: t.acceptedPaymentMethods.contains('MOBILE_MONEY'),
    currency: t.currency,
    currencyChosen: _currencyChosen(t.currency, t.departureCountryCode),
  );
  return (
    data: data,
    step: openingStepFor(data),
    itemPricesSettled: price == null || t.pricingMode == 'MIXED',
  );
}

/// Brouillon local repris dans le parcours en étapes.
///
/// - Brouillon du parcours ([TripFormDraft.wizard]) : sa saisie telle quelle,
///   à son écran (jamais au-delà du premier écran devenu incomplet, par
///   exemple après un départ passé). Un brouillon en six écrans est rouvert
///   sur l'écran correspondant ([TripFormDraft.legacyWizardStepMapping]).
/// - Brouillon de l'ancien formulaire en trois étapes, ou formulaire rempli
///   par « Créer avec l'IA » : mêmes conversions qu'un modèle, ouvert sur le
///   récapitulatif s'il est complet, sinon sur le premier écran incomplet.
///
/// [suggestedPricePerKg] : prix posé quand le brouillon n'a pas de prix au
/// kilo ; à défaut, la médiane embarquée de la devise.
TripWizardImport importLocalDraft(
  TripFormDraft d, {
  double? suggestedPricePerKg,
}) {
  final raw = d.wizardData;
  if (d.wizard && raw != null) {
    final data = TripWizardData.fromJson(raw);
    final opening = openingStepFor(data);
    final step = TripWizardStep.values[d.step.clamp(0, opening.index)];
    // Écran des prix par article déjà atteint : le voyageur les y a vus
    // (ou réglés). Dans un brouillon en six écrans, ils étaient sur l'écran
    // des kilos et du prix, devenu celui des kilos.
    final seenAt = d.legacyWizardSteps
        ? TripWizardStep.kilos
        : TripWizardStep.itemPrices;
    return (data: data, step: step, itemPricesSettled: d.step >= seenAt.index);
  }
  final currency =
      SupportedCurrency.fromCode(d.currency ?? '') ??
      tripCurrencyForCountry(d.departureCountryCode);
  final price = _draftPrice(d, currency);
  final data = TripWizardData(
    departureCity: d.departureCity,
    departureCountryCode: d.departureCountryCode,
    arrivalCity: d.arrivalCity,
    arrivalCountryCode: d.arrivalCountryCode,
    departureDate: d.departureDate,
    departureTime: _time(d.departureTime),
    handoverDeadline: d.handoverDeadline,
    arrivalTime: _time(d.arrivalTime),
    arrivalDayOffset: d.arrivalTime == null ? 0 : d.arrivalDayOffset,
    stops: d.stops,
    recurrence: d.recurrenceEnabled
        ? TripRecurrenceFrequency.fromWire(d.recurrenceFrequency) ??
              TripRecurrenceFrequency.weekly
        : null,
    pickup: d.pickupAddress,
    delivery: d.deliveryAddress,
    description: d.description,
    availableKg: _kg(d.capacityUnit, d.availableKg),
    pricePerKg:
        price ?? suggestedPricePerKg ?? fallbackSuggestedPrice(currency),
    priceTouched: price != null,
    itemPricesOn: d.pricingMode == 'MIXED' || !d.kgPriceEnabled,
    negotiable: d.negotiable,
    accepted: {...d.acceptedContent, ...d.customAccepted}.toList(),
    refused: List.of(d.refusedTypes),
    cash: d.cashEnabled,
    card: d.cardEnabled,
    mobileMoney: d.mobileMoneyEnabled,
    currency: d.currency,
    currencyChosen: _currencyChosen(d.currency, d.departureCountryCode),
  );
  return (
    data: data,
    step: openingStepFor(data),
    itemPricesSettled: data.itemPricesOn,
  );
}

/// Formulaire rempli par « Créer avec l'IA » (brouillon de
/// `TripAiDraftMapper.toFormDraft`) : mêmes conversions qu'un ancien
/// brouillon, et la création le mesure (`fromAi`).
TripWizardImport importAiDraft(TripFormDraft d) {
  final imported = importLocalDraft(d);
  return (
    data: imported.data.copyWith(fromAi: true),
    step: imported.step,
    itemPricesSettled: imported.itemPricesSettled,
  );
}

/// Brouillon local du parcours en étapes, à l'écran [step]. Les champs
/// de l'ancien formulaire sont remplis aussi : si le test A/B renvoie ce
/// voyageur vers l'ancien formulaire, il retrouve sa saisie (en avion, kilos
/// libres, prix « Autre prix », contenus du catalogue [catalogLabels]
/// séparés des contenus libres, comme l'ancien formulaire les range).
TripFormDraft wizardDraftFrom(
  TripWizardData data,
  TripWizardStep step, {
  List<TripLegDraft> legs = const [],
  Iterable<String>? catalogLabels,
}) {
  final catalog = (catalogLabels ?? fallbackCatalog.map((c) => c.label))
      .toSet();
  final price = data.pricePerKg;
  final currency = data.currency;
  final presets = KgPriceReference.forCurrency(
    SupportedCurrency.fromCode(currency ?? '') ??
        tripCurrencyForCountry(data.departureCountryCode),
  ).presets;
  return TripFormDraft(
    step: step.index,
    wizard: true,
    wizardData: data.toJson(),
    currency: currency,
    departureCity: data.departureCity,
    departureCountryCode: data.departureCountryCode,
    arrivalCity: data.arrivalCity,
    arrivalCountryCode: data.arrivalCountryCode,
    departureDate: data.departureDate,
    departureTime: _hhmm(data.departureTime),
    arrivalTime: _hhmm(data.arrivalTime),
    arrivalDayOffset: data.arrivalDayOffset,
    handoverDeadline: data.handoverDeadline,
    transportMode: 'PLANE',
    stops: data.stops,
    pickupAddress: data.pickup,
    deliveryAddress: data.delivery,
    departureStoreId: storeIdOf(data.pickup),
    arrivalStoreId: storeIdOf(data.delivery),
    availableKg: data.availableKg,
    capacityUnit: 'KG_EXACT',
    pricingMode: data.itemPricesOn ? 'MIXED' : 'KG',
    priceOption: price == null ? -1 : presets.length,
    customPrice: price,
    customPriceText: price == null ? '' : formatKgPrice(price),
    acceptedContent: data.accepted.where(catalog.contains).toList(),
    customAccepted: data.accepted.where((c) => !catalog.contains(c)).toList(),
    refusedTypes: List.of(data.refused),
    description: data.description,
    cashEnabled: data.cash,
    cardEnabled: data.card,
    mobileMoneyEnabled: data.mobileMoney,
    negotiable: data.negotiable,
    legs: legs,
    recurrenceEnabled: data.recurrence != null,
    recurrenceFrequency: data.recurrence?.wire,
  );
}

/// Kilos d'un modèle ou brouillon : la valise devient des kilos libres ; le
/// nombre de kilos saisi reste (deux valises de 23 kg = 46 kg).
double _kg(String? unit, double? kg) {
  if (kg != null && kg > 0) return kg;
  return switch (unit) {
    'SUITCASE_32KG' => 32,
    _ => 23,
  };
}

/// Prix au kilo choisi dans l'ancien formulaire : une puce de la devise, ou
/// « Autre prix ». `null` : aucun (puce non choisie, grille seule).
double? _draftPrice(TripFormDraft d, SupportedCurrency currency) {
  if (!d.kgPriceEnabled || d.priceOption < 0) return null;
  final presets = KgPriceReference.forCurrency(currency).presets;
  if (d.priceOption >= presets.length) {
    final custom = d.customPrice;
    return custom != null && custom > 0 ? custom : null;
  }
  return presets[d.priceOption];
}

/// Une devise différente de celle du pays de départ est un choix du
/// voyageur : le pays ne la remplacera pas.
bool _currencyChosen(String? currency, String? countryCode) =>
    currency != null && currency != tripCurrencyForCountry(countryCode).code;

TimeOfDay? _time(String? hhmm) {
  if (hhmm == null) return null;
  final parts = hhmm.split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
    return null;
  }
  return TimeOfDay(hour: h, minute: m);
}

String? _hhmm(TimeOfDay? t) => t == null
    ? null
    : '${t.hour.toString().padLeft(2, '0')}:'
          '${t.minute.toString().padLeft(2, '0')}';
