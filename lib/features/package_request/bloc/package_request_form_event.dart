import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/package_request/bloc/package_request_form_state.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/data/models/trip_city_gap.dart';
import 'package:equatable/equatable.dart';

sealed class PackageRequestFormEvent extends Equatable {
  const PackageRequestFormEvent();
  @override
  List<Object?> get props => [];
}

class FormStep1Submitted extends PackageRequestFormEvent {
  const FormStep1Submitted({
    required this.departureCity,
    required this.arrivalCity,
    this.countries = kNoCityCountries,
    required this.desiredDate,
    required this.dateToleranceDays,
    required this.transportMode,
  });
  final String departureCity;
  final String arrivalCity;
  final CityCountries countries;

  /// Null : demande sans date (« Date flexible »).
  final DateTime? desiredDate;

  /// Null quand [desiredDate] l'est.
  final int? dateToleranceDays;
  final TransportMode transportMode;

  @override
  List<Object?> get props => [
    departureCity,
    arrivalCity,
    countries,
    desiredDate,
    dateToleranceDays,
    transportMode,
  ];
}

/// Retire la date de départ (et sa souplesse) déjà choisie : la demande
/// devient « Date flexible ».
class FormDesiredDateCleared extends PackageRequestFormEvent {
  const FormDesiredDateCleared();
}

class FormStep2Submitted extends PackageRequestFormEvent {
  const FormStep2Submitted({
    required this.weightKg,
    required this.parcelSize,
    this.categories = const [],
    this.description,
    required this.parcelValue,
    required this.parcelValueCurrency,
    required this.customsRiskAcknowledged,
  });
  final double weightKg;
  final ParcelSize parcelSize;
  final List<String> categories;
  final String? description;

  /// Valeur estimée du colis, dans [parcelValueCurrency] (yadony-back #810).
  final double parcelValue;

  /// Devise propre à la valeur, fixée à l'étape 2.
  final SupportedCurrency parcelValueCurrency;

  /// Case douane cochée : vrai seulement au-delà de 500 € (équivalent).
  final bool customsRiskAcknowledged;

  @override
  List<Object?> get props => [
    weightKg,
    parcelSize,
    categories,
    description,
    parcelValue,
    parcelValueCurrency,
    customsRiskAcknowledged,
  ];
}

class FormStep3Submitted extends PackageRequestFormEvent {
  const FormStep3Submitted({
    this.targetPriceEur,
    this.photoKeys,
    this.saveAsDraft = false,
  });
  final double? targetPriceEur;

  /// Clés S3 des photos colis. null = conserver (édition) ; liste = remplacer.
  final List<String>? photoKeys;

  /// true → POST avec saveAsDraft. Ignoré en édition : un brouillon édité
  /// reste un brouillon côté backend, aucun signal à envoyer.
  final bool saveAsDraft;

  @override
  List<Object?> get props => [targetPriceEur, photoKeys, saveAsDraft];
}

class FormStepBack extends PackageRequestFormEvent {
  const FormStepBack();
}

class FormReset extends PackageRequestFormEvent {
  const FormReset();
}

/// Reprise d'un brouillon local : [draft] remplace la saisie, étape comprise.
class FormDraftRestored extends PackageRequestFormEvent {
  const FormDraftRestored(this.draft, {this.fromAi = false});
  final PackageRequestFormState draft;

  /// Brouillon rempli par « Créer avec l'IA » (propriété analytics `from_ai`).
  final bool fromAi;

  @override
  List<Object?> get props => [draft, fromAi];
}

class PackageRequestNegotiableToggled extends PackageRequestFormEvent {
  const PackageRequestNegotiableToggled(this.value);
  final bool value;

  @override
  List<Object?> get props => [value];
}

class PackageRequestPaymentMethodToggled extends PackageRequestFormEvent {
  const PackageRequestPaymentMethodToggled(this.method);
  final PaymentMethod method;

  @override
  List<Object?> get props => [method];
}

class PackageRequestTotalBudgetChanged extends PackageRequestFormEvent {
  const PackageRequestTotalBudgetChanged(this.value);
  final double? value;

  @override
  List<Object?> get props => [value];
}

/// Devise choisie pour la demande, sélectionnée à l'étape budget.
class PackageRequestCurrencyChanged extends PackageRequestFormEvent {
  const PackageRequestCurrencyChanged(this.currency);
  final SupportedCurrency currency;

  @override
  List<Object?> get props => [currency];
}

class PackageRequestPromoCodeChanged extends PackageRequestFormEvent {
  const PackageRequestPromoCodeChanged(this.value);

  /// null ou vide → efface le code (cf. copyWith(clearPromoCode: true)).
  final String? value;

  @override
  List<Object?> get props => [value];
}
